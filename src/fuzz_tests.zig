const std = @import("std");

const bounded = @import("bounded");
const host_module = @import("host.zig");
const http = @import("http.zig");
const query = @import("query.zig");
const stream = @import("stream.zig");

const assert = std.debug.assert;

const Host = host_module.Host;
const PRNG = std.Random.DefaultPrng;

const Fuzzer = enum {
    frames,
    host,
    http,
    query,
    smoke,
};

const Options = struct {
    events_max: u32,
    seed: u64,
};

const arguments_bytes_max: u32 = 4096;
const events_max_default: u32 = 20_000;
const events_max_smoke: u32 = 512;
const frame_count_max: u32 = 16;
const frame_payload_bytes_max: u32 = 256;
const mutation_count_max: u32 = 4;
const seed_smoke: u64 = 0x5eed;
const text_bytes_max: u32 = 64 * 1024;
const usage_text = "usage: fuzz <frames|host|http|query|smoke> [seed]\n";

comptime {
    assert(events_max_smoke < events_max_default);
    assert(frame_count_max * (frame_payload_bytes_max + 8) <= text_bytes_max);
}

const Text = bounded.ArrayType(u8, text_bytes_max);

const State = struct {
    prng: PRNG,
    text: Text,
    text_other: Text,
};

pub fn main(init: std.process.Init) !void {
    assert(init.minimal.args.vector.len < std.math.maxInt(u32));

    const arguments = try init.minimal.args.toSlice(init.arena.allocator());
    if (arguments.len < 2) return usage();
    if (arguments.len > 3) return usage();

    const fuzzer = std.meta.stringToEnum(Fuzzer, arguments[1]) orelse return usage();
    const seed_text = if (arguments.len == 3) arguments[2] else "";
    const state = try init.gpa.create(State);
    defer init.gpa.destroy(state);

    if (fuzzer == .smoke) {
        if (seed_text.len > 0) return usage();

        for (std.enums.values(Fuzzer)) |each| {
            if (each == .smoke) continue;

            try run(state, each, &.{ .events_max = events_max_smoke, .seed = seed_smoke });
        }

        return;
    }

    const seed = if (seed_text.len == 0) seed_random(init.io) else try seed_parse(seed_text);

    try run(state, fuzzer, &.{ .events_max = events_max_default, .seed = seed });
}

fn usage() error{ArgumentsInvalid} {
    assert(usage_text.len > 0);

    std.debug.print("{s}", .{usage_text});

    return error.ArgumentsInvalid;
}

fn seed_parse(text: []const u8) error{ArgumentsInvalid}!u64 {
    assert(text.len > 0);
    assert(text.len <= arguments_bytes_max);

    const result = std.fmt.parseInt(u64, text, 10) catch return usage();
    return result;
}

fn seed_random(io: std.Io) u64 {
    var result: u64 = 0;

    io.random(std.mem.asBytes(&result));

    return result;
}

fn run(state: *State, fuzzer: Fuzzer, options: *const Options) !void {
    assert(fuzzer != .smoke);
    assert(options.events_max > 0);

    std.debug.print("fuzz {t}: seed={d} events_max={d}\n", .{
        fuzzer,
        options.seed,
        options.events_max,
    });

    state.prng = .init(options.seed);
    state.text = .empty;
    state.text_other = .empty;

    for (0..options.events_max) |_| {
        switch (fuzzer) {
            .frames => try frames_event(state),
            .host => try host_event(state),
            .http => try http_event(state),
            .query => try query_event(state),
            .smoke => unreachable,
        }
    }
}

fn text_mutate(prng: *PRNG, text: *Text) void {
    assert(text.count <= text_bytes_max);

    const random = prng.random();
    const alphabet = "{}[]:,\"\\ -+.eE0123456789tfnaulrsx\x00\x1f\xc3\xff";
    const position = random.uintAtMost(u32, text.count);
    const replacement = alphabet[random.uintLessThan(u32, alphabet.len)];
    const bytes = text.slice_mutable();

    switch (random.uintLessThan(u32, 3)) {
        0 => {
            if (text.full()) return;

            text.resize_assume_capacity(text.count + 1);

            const grown = text.slice_mutable();

            std.mem.copyBackwards(u8, grown[position + 1 ..], grown[position .. grown.len - 1]);
            grown[position] = replacement;
        },
        1 => {
            if (position == bytes.len) return;

            std.mem.copyForwards(u8, bytes[position .. bytes.len - 1], bytes[position + 1 ..]);
            text.truncate(text.count - 1);
        },
        2 => {
            if (position == bytes.len) return;

            bytes[position] = replacement;
        },
        else => unreachable,
    }
}

const HeadModel = struct {
    api_version: []const u8,
    chunked: bool,
    content_kind: http.ContentKind,
    content_length: ?u64,
    media: []const u8,
    status: u16,
};

const media_types = [_][]const u8{
    "application/json",
    "application/vnd.docker.multiplexed-stream",
    "application/vnd.docker.raw-stream",
    "text/plain; charset=utf-8",
};

const media_kinds = [_]http.ContentKind{ .json, .multiplexed, .raw, .other };

comptime {
    assert(media_types.len == media_kinds.len);
}

fn http_event(state: *State) !void {
    assert(state.text.count <= text_bytes_max);
    assert(http.head_bytes_max <= text_bytes_max);

    const random = state.prng.random();
    const media_index = random.uintLessThan(u32, media_types.len);

    const model = HeadModel{
        .api_version = if (random.boolean()) "1.55" else "",
        .chunked = random.boolean(),
        .content_kind = media_kinds[media_index],
        .content_length = if (random.boolean()) random.int(u64) else null,
        .media = media_types[media_index],
        .status = random.intRangeAtMost(u16, 100, 599),
    };

    var writer: std.Io.Writer = .fixed(&state.text.buffer);

    try head_write(&state.prng, &writer, &model);

    var head: http.Head = undefined;

    try http.head_parse(writer.buffered(), &head);
    try std.testing.expectEqual(model.status, head.status);
    try std.testing.expectEqual(model.chunked, head.chunked);
    try std.testing.expectEqual(model.content_kind, head.content_kind);
    try std.testing.expectEqual(model.content_length, head.content_length);
    try std.testing.expectEqualStrings(model.api_version, head.api_version.slice());

    state.text.resize_assume_capacity(@intCast(writer.buffered().len));

    for (0..random.intRangeAtMost(u32, 1, mutation_count_max)) |_| {
        text_mutate(&state.prng, &state.text);
    }

    http.head_parse(state.text.slice(), &head) catch |err| switch (err) {
        error.ResponseInvalid => return,
    };

    assert(head.status >= 100);
    assert(head.status < 600);
}

fn head_write(prng: *PRNG, writer: *std.Io.Writer, model: *const HeadModel) !void {
    assert(model.status >= 100);
    assert(writer.buffer.len >= http.head_bytes_max);

    try writer.print("HTTP/1.1 {d} Reason\r\n", .{model.status});
    try header_write(prng, writer, .{ .name = "Content-Type", .value = model.media });

    if (model.api_version.len > 0) {
        try header_write(prng, writer, .{ .name = "Api-Version", .value = model.api_version });
    }

    if (model.chunked) {
        try header_write(prng, writer, .{ .name = "Transfer-Encoding", .value = "chunked" });
    }

    if (model.content_length) |length| {
        var buffer: [24]u8 = undefined;
        const text = try std.mem.print(&buffer, "{d}", .{length});

        try header_write(prng, writer, .{ .name = "Content-Length", .value = text });
    }

    for (0..prng.random().uintAtMost(u32, 3)) |_| {
        try header_write(prng, writer, .{ .name = "X-Unknown-Header", .value = "value" });
    }

    try writer.writeAll("\r\n");
}

fn header_write(prng: *PRNG, writer: *std.Io.Writer, header: http.Header) !void {
    assert(header.name.len > 0);
    assert(header.value.len > 0);

    const random = prng.random();

    for (header.name) |byte| {
        const flipped = if (random.boolean()) std.ascii.toLower(byte) else std.ascii.toUpper(byte);

        try writer.writeByte(flipped);
    }

    try writer.print(":{s}{s}\r\n", .{ if (random.boolean()) " " else "", header.value });
}

const FrameModel = struct {
    count: u32,
    kinds: [frame_count_max]u8,
    lengths: [frame_count_max]u32,
};

const FrameExpectation = struct {
    boundary: bool,
    payload_length: u32,
};

fn frames_event(state: *State) !void {
    assert(state.text.count <= text_bytes_max);
    assert(state.text_other.count <= text_bytes_max);

    const random = state.prng.random();

    var model: FrameModel = .{
        .count = random.uintAtMost(u32, frame_count_max),
        .kinds = undefined,
        .lengths = undefined,
    };

    state.text.clear();
    state.text_other.clear();

    for (0..model.count) |index| {
        model.kinds[index] = random.uintAtMost(u8, 3);
        model.lengths[index] = random.uintAtMost(u32, frame_payload_bytes_max);

        var header: [8]u8 = .{ model.kinds[index], 0, 0, 0, 0, 0, 0, 0 };

        std.mem.writeInt(u32, header[4..8], model.lengths[index], .big);

        try state.text.push_slice(&header);

        const payload = state.text_other.slice_unused()[0..model.lengths[index]];

        random.bytes(payload);
        state.text_other.resize_assume_capacity(state.text_other.count + model.lengths[index]);

        try state.text.push_slice(payload);
    }

    try frames_verify(state, &model);
}

fn frames_expectation(model: *const FrameModel, truncation: u32) FrameExpectation {
    assert(model.count <= frame_count_max);
    assert(truncation <= model.count * (frame_payload_bytes_max + 8));

    var offset: u32 = 0;
    var payload_length: u32 = 0;

    for (model.lengths[0..model.count]) |length| {
        if (truncation == offset) return .{ .boundary = true, .payload_length = payload_length };

        if (truncation < offset + 8 + length) {
            return .{ .boundary = false, .payload_length = payload_length };
        }

        offset += 8 + length;
        payload_length += length;
    }

    assert(truncation == offset);

    return .{ .boundary = true, .payload_length = payload_length };
}

fn frames_verify(state: *State, model: *const FrameModel) !void {
    assert(model.count <= frame_count_max);
    assert(state.text_other.count <= text_bytes_max);

    const random = state.prng.random();
    const length = state.text.count;
    const truncation = if (random.boolean()) random.uintAtMost(u32, length) else length;
    const expectation = frames_expectation(model, truncation);
    var padded: [text_bytes_max + 8]u8 = undefined;

    @memcpy(padded[0..truncation], state.text.slice()[0..truncation]);

    var reader: std.Io.Reader = .fixed(padded[0..@max(truncation, 8)]);

    reader.end = truncation;

    var frames: stream.FrameReader = .init(&reader, true);
    var received: [text_bytes_max]u8 = undefined;
    var received_count: u32 = 0;
    var buffer: [64]u8 = undefined;

    for (0..text_bytes_max) |_| {
        const size = random.intRangeAtMost(u32, 1, buffer.len);

        const next = frames.next(buffer[0..size]) catch |err| {
            try std.testing.expectEqual(error.ResponseInvalid, err);
            try std.testing.expect(!expectation.boundary);

            break;
        };

        switch (next) {
            .end => {
                try std.testing.expect(expectation.boundary);
                try std.testing.expectEqual(expectation.payload_length, received_count);

                break;
            },
            .frame => |frame| {
                @memcpy(received[received_count..][0..frame.bytes.len], frame.bytes);
                received_count += @intCast(frame.bytes.len);
            },
        }
    }

    const payload = state.text_other.slice();

    try std.testing.expect(received_count <= payload.len);
    try std.testing.expectEqualSlices(u8, payload[0..received_count], received[0..received_count]);
}

const QueryFuzz = struct {
    value: []const u8,

    pub const query = .{ .value = .{ .format = .plain, .name = "value" } };
};

fn query_event(state: *State) !void {
    assert(state.text.count <= text_bytes_max);
    assert(state.text_other.count <= text_bytes_max);

    const random = state.prng.random();
    var raw: [256]u8 = undefined;
    const length = random.uintAtMost(u32, raw.len);

    random.bytes(raw[0..length]);

    var buffer: [256 * 3 + 64]u8 = undefined;
    var scratch: [64]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);
    var target: query.Target = .init(&writer, &scratch);
    const parameters = QueryFuzz{ .value = raw[0..length] };

    try query.write(QueryFuzz, &parameters, &target);

    const written = writer.buffered();

    try std.testing.expect(std.mem.startsWith(u8, written, "?value="));

    for (written[7..]) |byte| {
        try std.testing.expect(std.mem.findScalar(u8, "&=#? ", byte) == null);
    }

    const decoded = std.Uri.percentDecodeInPlace(buffer[7..written.len]);

    try std.testing.expectEqualSlices(u8, raw[0..length], decoded);
}

const host_schemes = [_][]const u8{
    "unix://",
    "tcp://",
    "http://",
    "npipe://",
    "ssh://",
    "",
    "tcp://[",
};

fn host_event(state: *State) !void {
    assert(state.text.count <= text_bytes_max);
    assert(host_module.path_bytes_max < text_bytes_max);

    const random = state.prng.random();
    const name_alphabet = "abcdefghijklmnopqrstuvwxyz0123456789.-/";
    var buffer: [128]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);

    try writer.writeAll(host_schemes[random.uintLessThan(u32, host_schemes.len)]);

    for (0..random.intRangeAtMost(u32, 1, 32)) |_| {
        try writer.writeByte(name_alphabet[random.uintLessThan(u32, name_alphabet.len)]);
    }

    if (random.boolean()) try writer.print(":{d}", .{random.int(u16)});

    var host: Host = undefined;

    try host_valid_check(state);

    host_module.parse(writer.buffered(), &host) catch |err| switch (err) {
        error.ConfigurationInvalid,
        error.ContextInvalid,
        error.ContextMissing,
        error.HostInvalid,
        error.PathTooLong,
        error.TransportUnsupported,
        => return,
    };

    switch (host) {
        .pipe => |*pipe| {
            try std.testing.expect(std.mem.startsWith(u8, pipe.slice(), "\\\\.\\pipe\\"));
        },
        .tcp => |*address| {
            try std.testing.expect(address.port > 0);
            try std.testing.expect(address.name.count > 0);
        },
        .unix => |*socket| try std.testing.expect(socket.slice()[0] == '/'),
    }
}

const HostKind = enum {
    pipe,
    tcp,
    unix,
};

fn host_valid_check(state: *State) !void {
    assert(state.text.count <= text_bytes_max);
    assert(host_module.address_bytes_max >= 64);

    const random = state.prng.random();
    const name_alphabet = "abcdefghijklmnopqrstuvwxyz0123456789.-_";
    const kind = random.enumValue(HostKind);
    const port: ?u16 = if (random.boolean()) random.intRangeAtMost(u16, 1, 65535) else null;
    var name_buffer: [64]u8 = undefined;
    var text_buffer: [128]u8 = undefined;
    var host: Host = undefined;

    const name = name_buffer[0..random.intRangeAtMost(u32, 1, name_buffer.len)];

    for (name) |*byte| byte.* = name_alphabet[random.uintLessThan(u32, name_alphabet.len)];

    const text = switch (kind) {
        .pipe => try std.mem.print(&text_buffer, "npipe:////./pipe/{s}", .{name}),
        .tcp => if (port) |value|
            try std.mem.print(&text_buffer, "tcp://{s}:{d}", .{ name, value })
        else
            try std.mem.print(&text_buffer, "tcp://{s}", .{name}),
        .unix => try std.mem.print(&text_buffer, "unix:///{s}", .{name}),
    };

    try host_module.parse(text, &host);

    switch (kind) {
        .pipe => {
            try std.testing.expectStringStartsWith(host.pipe.slice(), "\\\\.\\pipe\\");
            try std.testing.expectEqualStrings(name, host.pipe.slice()[9..]);
        },
        .tcp => {
            try std.testing.expectEqualStrings(name, host.tcp.name.slice());
            try std.testing.expectEqual(port orelse host_module.port_plain_default, host.tcp.port);
        },
        .unix => try std.testing.expectEqualStrings(name, host.unix.slice()[1..]),
    }
}
