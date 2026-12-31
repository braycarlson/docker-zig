const std = @import("std");

const client_module = @import("client.zig");

const assert = std.debug.assert;

const Client = client_module.Client;
const Error = client_module.Error;

pub const frame_empty_count_max: u32 = 1024;
pub const frame_header_bytes: u32 = 8;
pub const line_blank_count_max: u32 = 1024;
pub const websocket_control_count_max: u32 = 64;
pub const websocket_mask_chunk_bytes: u32 = 4096;

comptime {
    assert(frame_header_bytes == 8);
    assert(websocket_mask_chunk_bytes % 4 == 0);
}

pub const Frame = struct {
    bytes: []const u8,
    kind: Kind,

    pub const Kind = enum {
        stderr,
        stdin,
        stdout,
        system,
    };

    pub const Next = union(enum) {
        end,
        frame: Frame,
    };
};

pub const ByteStream = struct {
    client: *Client,
    reader: *std.Io.Reader,

    pub fn read(byte_stream: *ByteStream, buffer: []u8) Error!u32 {
        assert(byte_stream.client.phase == .streaming);
        assert(buffer.len > 0);

        const count = try partial_read(byte_stream.reader, buffer);

        if (count == 0) try byte_stream.client.body_end_check();

        return count;
    }

    pub fn close(byte_stream: *ByteStream) void {
        assert(byte_stream.client.phase == .streaming);

        byte_stream.client.stream_close();

        assert(byte_stream.client.phase == .idle);
    }
};

pub const FrameReader = struct {
    kind: Frame.Kind,
    multiplexed: bool,
    reader: *std.Io.Reader,
    remaining: u32,

    pub fn init(reader: *std.Io.Reader, multiplexed: bool) FrameReader {
        assert(reader.buffer.len >= frame_header_bytes);

        const result = FrameReader{
            .kind = .stdout,
            .multiplexed = multiplexed,
            .reader = reader,
            .remaining = 0,
        };

        assert(result.remaining == 0);

        return result;
    }

    pub fn next(frame_reader: *FrameReader, buffer: []u8) Error!Frame.Next {
        assert(buffer.len > 0);
        assert(frame_reader.reader.buffer.len >= frame_header_bytes);

        if (!frame_reader.multiplexed) {
            const count = try partial_read(frame_reader.reader, buffer);
            if (count == 0) return .end;
            return .{ .frame = .{ .bytes = buffer[0..count], .kind = .stdout } };
        }

        if (frame_reader.remaining == 0) {
            for (0..frame_empty_count_max + 1) |_| {
                if (!try frame_reader.header_read()) return .end;
                if (frame_reader.remaining > 0) break;
            } else return error.ResponseInvalid;
        }

        const wanted = @min(frame_reader.remaining, buffer.len);
        const count = try partial_read(frame_reader.reader, buffer[0..wanted]);
        if (count == 0) return error.ResponseInvalid;

        frame_reader.remaining -= count;

        return .{ .frame = .{ .bytes = buffer[0..count], .kind = frame_reader.kind } };
    }

    fn header_read(frame_reader: *FrameReader) Error!bool {
        assert(frame_reader.multiplexed);
        assert(frame_reader.remaining == 0);

        frame_reader.reader.fill(1) catch |err| return switch (err) {
            error.EndOfStream => false,
            error.ReadFailed => error.ReadFailed,
        };

        const header = frame_reader.reader.takeArray(frame_header_bytes) catch |err| {
            return switch (err) {
                error.EndOfStream => error.ResponseInvalid,
                error.ReadFailed => error.ReadFailed,
            };
        };

        frame_reader.kind = switch (header[0]) {
            0 => .stdin,
            1 => .stdout,
            2 => .stderr,
            3 => .system,
            else => return error.ResponseInvalid,
        };

        frame_reader.remaining = std.mem.readInt(u32, header[4..8], .big);

        return true;
    }
};

pub const FrameStream = struct {
    client: *Client,
    frames: FrameReader,

    pub fn next(frame_stream: *FrameStream, buffer: []u8) Error!Frame.Next {
        assert(frame_stream.client.phase == .streaming);
        assert(buffer.len > 0);

        const result = try frame_stream.frames.next(buffer);

        if (result == .end) try frame_stream.client.body_end_check();

        return result;
    }

    pub fn close(frame_stream: *FrameStream) void {
        assert(frame_stream.client.phase == .streaming);

        frame_stream.client.stream_close();

        assert(frame_stream.client.phase == .idle);
    }
};

pub fn MessageStreamType(comptime Message: type) type {
    comptime assert(@hasDecl(Message, "json"));

    return struct {
        client: *Client,
        reader: *std.Io.Reader,

        const MessageStream = @This();

        pub fn next(message_stream: *MessageStream, message: *Message) Error!bool {
            assert(message_stream.client.phase == .streaming);
            assert(message_stream.reader.buffer.len > 0);

            const client = message_stream.client;

            for (0..line_blank_count_max + 1) |_| {
                const line = message_stream.reader.takeDelimiter('\n') catch |err| {
                    return switch (err) {
                        error.ReadFailed => error.ReadFailed,
                        error.StreamTooLong => error.ResponseTooLarge,
                    };
                } orelse {
                    try client.body_end_check();

                    return false;
                };

                const content = std.mem.trim(u8, line, " \t\r\x1e");
                if (content.len == 0) continue;

                client.region.reset();

                try client.body_decode(Message, content, message);

                try failure_raise(Message, client, message);

                return true;
            }

            return error.ResponseInvalid;
        }

        pub fn close(message_stream: *MessageStream) void {
            assert(message_stream.client.phase == .streaming);

            message_stream.client.stream_close();

            assert(message_stream.client.phase == .idle);
        }
    };
}

fn failure_raise(comptime Message: type, client: *Client, message: *const Message) Error!void {
    comptime assert(@hasDecl(Message, "json"));
    assert(client.phase == .streaming);

    if (comptime !@hasField(Message, "error_detail")) return;

    const detail = message.error_detail orelse return;
    const text = detail.message orelse "";
    const length = @min(text.len, client_module.diagnostic_bytes_max);

    client.diagnostic.status = client.head.status;

    client.diagnostic.message.clear();
    client.diagnostic.message.push_slice_assume_capacity(text[0..length]);

    return error.StreamFailed;
}

pub const Hijack = struct {
    client: *Client,
    frames: FrameReader,

    pub fn input(hijack: *Hijack) *std.Io.Writer {
        assert(hijack.client.phase == .hijacked);
        assert(hijack.client.connection != .closed);

        return hijack.client.connection.writer();
    }

    pub fn input_close(hijack: *Hijack) Error!void {
        assert(hijack.client.phase == .hijacked);
        assert(hijack.client.connection != .closed);

        hijack.client.connection.write_close(hijack.client.io) catch return error.WriteFailed;
    }

    pub fn next(hijack: *Hijack, buffer: []u8) Error!Frame.Next {
        assert(hijack.client.phase == .hijacked);
        assert(buffer.len > 0);

        return hijack.frames.next(buffer);
    }

    pub fn close(hijack: *Hijack) void {
        assert(hijack.client.phase == .hijacked);

        hijack.client.stream_close();

        assert(hijack.client.phase == .idle);
    }
};

const WebSocketHeader = struct {
    length: u64,
    opcode: WebSocket.Opcode,
};

const WebSocketHeaderRead = union(enum) {
    end,
    header: WebSocketHeader,
};

pub const WebSocket = struct {
    client: *Client,

    pub const Opcode = enum(u4) {
        binary = 2,
        close = 8,
        continuation = 0,
        ping = 9,
        pong = 10,
        text = 1,
    };

    pub const Message = struct {
        bytes: []const u8,
        opcode: Opcode,
    };

    pub const Next = union(enum) {
        end,
        message: Message,
    };

    pub fn message_write(
        socket: *WebSocket,
        opcode: WebSocket.Opcode,
        payload: []const u8,
    ) Error!void {
        assert(socket.client.phase == .hijacked);
        assert(opcode == .text or opcode == .binary);
        assert(payload.len <= std.math.maxInt(u63));

        try socket.frame_write(opcode, payload);
    }

    pub fn message_next(socket: *WebSocket, buffer: []u8) Error!WebSocket.Next {
        assert(socket.client.phase == .hijacked);
        assert(buffer.len > 0);

        const reader = socket.client.connection.reader();

        for (0..websocket_control_count_max + 1) |_| {
            const header = switch (try header_read(reader)) {
                .end => return .end,
                .header => |header| header,
            };

            if (header.length > buffer.len) return error.ResponseTooLarge;

            const payload = buffer[0..@intCast(header.length)];

            reader.readSliceAll(payload) catch return error.ResponseInvalid;

            switch (header.opcode) {
                .binary, .continuation, .text => {
                    return .{ .message = .{ .bytes = payload, .opcode = header.opcode } };
                },
                .close => {
                    try socket.frame_write(.close, payload[0..@min(payload.len, 125)]);

                    return .end;
                },
                .ping => try socket.frame_write(.pong, payload[0..@min(payload.len, 125)]),
                .pong => {},
            }
        }

        return error.ResponseInvalid;
    }

    pub fn close(socket: *WebSocket) void {
        assert(socket.client.phase == .hijacked);

        socket.client.stream_close();

        assert(socket.client.phase == .idle);
    }

    pub fn close_graceful(socket: *WebSocket) Error!void {
        assert(socket.client.phase == .hijacked);

        const written = socket.frame_write(.close, &.{ 0x03, 0xe8 });

        socket.client.stream_close();

        assert(socket.client.phase == .idle);

        return written;
    }

    fn frame_write(socket: *WebSocket, opcode: WebSocket.Opcode, payload: []const u8) Error!void {
        assert(socket.client.phase == .hijacked);
        assert(opcode != .continuation);
        assert(payload.len <= std.math.maxInt(u63));

        const writer = socket.client.connection.writer();
        var mask: [4]u8 = undefined;

        socket.client.io.randomSecure(&mask) catch return error.WriteFailed;

        var header: [14]u8 = undefined;
        const header_length = header_encode(&header, opcode, payload.len, &mask);

        writer.writeAll(header[0..header_length]) catch return error.WriteFailed;

        var chunk: [websocket_mask_chunk_bytes]u8 = undefined;
        var offset: u64 = 0;

        while (offset < payload.len) {
            const count = @min(payload.len - offset, chunk.len);

            for (0..count) |index| {
                chunk[index] = payload[offset + index] ^ mask[(offset + index) % 4];
            }

            writer.writeAll(chunk[0..count]) catch return error.WriteFailed;

            offset += count;
        }

        writer.flush() catch return error.WriteFailed;
    }
};

fn header_encode(header: *[14]u8, opcode: WebSocket.Opcode, length: u64, mask: *const [4]u8) u32 {
    assert(opcode != .continuation);
    assert(length <= std.math.maxInt(u63));
    assert(header.len == 14);

    header[0] = 0x80 | @as(u8, @backingInt(opcode));

    var cursor: u32 = 2;

    if (length > std.math.maxInt(u16)) {
        header[1] = 0x80 | 127;

        std.mem.writeInt(u64, header[2..10], length, .big);
        cursor = 10;
    } else {
        if (length < 126) {
            header[1] = 0x80 | @as(u8, @intCast(length));
        } else {
            header[1] = 0x80 | 126;

            std.mem.writeInt(u16, header[2..4], @intCast(length), .big);
            cursor = 4;
        }
    }

    @memcpy(header[cursor..][0..4], mask);

    assert(cursor + 4 <= header.len);

    return cursor + 4;
}

fn header_read(reader: *std.Io.Reader) Error!WebSocketHeaderRead {
    assert(reader.buffer.len >= 14);

    reader.fill(1) catch |err| return switch (err) {
        error.EndOfStream => .end,
        error.ReadFailed => error.ReadFailed,
    };

    const prefix = reader.takeArray(2) catch return error.ResponseInvalid;
    const opcode = opcode_of(prefix[0] & 0x0f) orelse return error.ResponseInvalid;

    if (prefix[0] & 0x70 != 0) return error.ResponseInvalid;
    if (prefix[1] & 0x80 != 0) return error.ResponseInvalid;

    const short = prefix[1] & 0x7f;

    const length: u64 = switch (short) {
        126 => reader.takeInt(u16, .big) catch return error.ResponseInvalid,
        127 => reader.takeInt(u64, .big) catch return error.ResponseInvalid,
        else => short,
    };

    return .{ .header = .{ .length = length, .opcode = opcode } };
}

fn opcode_of(value: u8) ?WebSocket.Opcode {
    assert(value <= 0x0f);

    const result: ?WebSocket.Opcode = switch (value) {
        0 => .continuation,
        1 => .text,
        2 => .binary,
        8 => .close,
        9 => .ping,
        10 => .pong,
        else => null,
    };

    return result;
}

fn partial_read(reader: *std.Io.Reader, buffer: []u8) Error!u32 {
    assert(buffer.len > 0);
    assert(reader.buffer.len > 0);

    reader.fill(1) catch |err| return switch (err) {
        error.EndOfStream => 0,
        error.ReadFailed => error.ReadFailed,
    };

    const available = reader.buffered();
    const count: u32 = @intCast(@min(available.len, buffer.len));

    @memcpy(buffer[0..count], available[0..count]);
    reader.toss(count);

    assert(count > 0);

    return count;
}

const testing = std.testing;

test "multiplexed frames are split by stream and delivered in pieces" {
    const input = "\x01\x00\x00\x00\x00\x00\x00\x05hello" ++
        "\x02\x00\x00\x00\x00\x00\x00\x00" ++
        "\x02\x00\x00\x00\x00\x00\x00\x03err";

    const expected = [_]Frame{
        .{ .bytes = "hel", .kind = .stdout },
        .{ .bytes = "lo", .kind = .stdout },
        .{ .bytes = "err", .kind = .stderr },
    };

    var reader: std.Io.Reader = .fixed(input);
    var frames: FrameReader = .init(&reader, true);
    var buffer: [3]u8 = undefined;

    for (expected) |frame_expected| {
        const next = try frames.next(&buffer);

        try testing.expectEqualStrings(frame_expected.bytes, next.frame.bytes);
        try testing.expectEqual(frame_expected.kind, next.frame.kind);
    }

    const last = try frames.next(&buffer);

    try testing.expectEqual(Frame.Next.end, last);
}

test "a truncated frame or an unknown stream is refused" {
    const valid = "\x01\x00\x00\x00\x00\x00\x00\x01x";

    const inputs = [_][]const u8{
        valid ++ "\x01\x00\x00\x00\x00\x00",
        valid ++ "\x07\x00\x00\x00\x00\x00\x00\x01x",
        valid ++ "\x01\x00\x00\x00\x00\x00\x00\x09short",
    };

    for (inputs) |input| {
        var reader: std.Io.Reader = .fixed(input);
        var frames: FrameReader = .init(&reader, true);
        var buffer: [16]u8 = undefined;
        var refused = false;

        for (0..input.len + 1) |_| {
            const next = frames.next(&buffer) catch |err| {
                try testing.expectEqual(error.ResponseInvalid, err);

                refused = true;

                break;
            };

            if (next == .end) break;
        }

        try testing.expect(refused);
    }
}

test "a raw stream is delivered as standard output" {
    var reader: std.Io.Reader = .fixed("tty output");
    var frames: FrameReader = .init(&reader, false);
    var buffer: [64]u8 = undefined;

    const first = try frames.next(&buffer);
    const last = try frames.next(&buffer);

    try testing.expectEqualStrings("tty output", first.frame.bytes);
    try testing.expectEqual(Frame.Kind.stdout, first.frame.kind);
    try testing.expectEqual(Frame.Next.end, last);
}

test "empty frames up to the limit are skipped and one more is refused" {
    const empty = "\x01\x00\x00\x00\x00\x00\x00\x00";
    const data = "\x02\x00\x00\x00\x00\x00\x00\x01x";
    var input: [(frame_empty_count_max + 1) * empty.len + data.len]u8 = undefined;
    var buffer: [16]u8 = undefined;

    for ([_]u32{ frame_empty_count_max, frame_empty_count_max + 1 }) |empty_count| {
        const length = empty_count * empty.len + data.len;

        for (0..empty_count) |index| @memcpy(input[index * empty.len ..][0..empty.len], empty);

        @memcpy(input[empty_count * empty.len ..][0..data.len], data);

        var reader: std.Io.Reader = .fixed(input[0..length]);
        var frames: FrameReader = .init(&reader, true);
        const next = frames.next(&buffer);

        if (empty_count > frame_empty_count_max) {
            try testing.expectError(error.ResponseInvalid, next);
        } else {
            const frame = (try next).frame;

            try testing.expectEqualStrings("x", frame.bytes);
            try testing.expectEqual(Frame.Kind.stderr, frame.kind);
        }
    }
}

test "a stream of only empty frames ends cleanly" {
    const empty = "\x01\x00\x00\x00\x00\x00\x00\x00";
    var reader: std.Io.Reader = .fixed(empty ++ empty ++ empty);
    var frames: FrameReader = .init(&reader, true);
    var buffer: [16]u8 = undefined;

    const next = try frames.next(&buffer);

    try testing.expectEqual(Frame.Next.end, next);
}

test "a server frame that is masked, reserved, or cut short is refused" {
    const inputs = [_][]const u8{
        "\x81\x85abcd",
        "\xc1\x00",
        "\xa1\x00",
        "\x91\x00",
        "\x83\x00",
        "\x8b\x00",
        "\x81",
        "\x82\x7e\x01",
        "\x82\x7f\x00\x00\x00\x00",
    };

    for (inputs) |input| {
        var padded: [16]u8 = @splat(0);

        @memcpy(padded[0..input.len], input);

        var reader: std.Io.Reader = .fixed(&padded);

        reader.end = input.len;

        testing.expectError(error.ResponseInvalid, header_read(&reader)) catch |err| {
            std.debug.print("accepted: {x}\n", .{input});

            return err;
        };
    }

    var padded: [16]u8 = @splat(0);
    var reader: std.Io.Reader = .fixed(&padded);

    reader.end = 0;

    try testing.expectEqual(WebSocketHeaderRead.end, try header_read(&reader));
}

test "a frame header round trips through the reader" {
    var header: [14]u8 = undefined;
    const lengths = [_]u64{ 0, 125, 126, 65535, 65536, 1 << 40 };

    for (lengths) |length| {
        const header_length = header_encode(&header, .binary, length, &.{ 1, 2, 3, 4 });

        header[1] &= 0x7f;

        var padded: [14]u8 = @splat(0);

        @memcpy(padded[0 .. header_length - 4], header[0 .. header_length - 4]);

        var reader: std.Io.Reader = .fixed(&padded);
        const decoded = try header_read(&reader);

        try testing.expectEqual(length, decoded.header.length);
        try testing.expectEqual(WebSocket.Opcode.binary, decoded.header.opcode);
    }
}
