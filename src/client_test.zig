const std = @import("std");

const json = @import("json");

const api = @import("api.zig");
const bounded = @import("bounded");
const client_module = @import("client.zig");
const http = @import("http.zig");
const model = @import("model.zig");
const stream = @import("stream.zig");

const assert = std.debug.assert;
const testing = std.testing;

const Client = client_module.Client;
const Upload = client_module.Upload;

const capture_bytes_max: u32 = 1024 * 1024;
const head_line_count_max: u32 = 1024;
const reader_bytes: u32 = 128 * 1024;
const writer_bytes: u32 = 64 * 1024;
const Capture = bounded.ArrayType(u8, capture_bytes_max);
const Serving = std.Io.Future(std.Io.net.Server.AcceptError!void);
const sha1_options: std.crypto.hash.Sha1.Options = .{};

const Framing = enum {
    chunked,
    length,
};

const Daemon = struct {
    capture: Capture,
    client: *Client,
    reader_buffer: [reader_bytes]u8,
    response: []const u8,
    server: std.Io.net.Server,
    serving: ?Serving,
    websocket: bool,
    writer_buffer: [writer_bytes]u8,

    fn create() !*Daemon {
        const daemon = try testing.allocator.create(Daemon);
        errdefer testing.allocator.destroy(daemon);

        const address = try std.Io.net.IpAddress.parse("127.0.0.1", 0);

        daemon.server = try address.listen(testing.io, .{
            .kernel_backlog = 4,
            .mode = .stream,
            .protocol = .tcp,
            .reuse_address = false,
        });

        errdefer daemon.server.deinit(testing.io);

        daemon.client = try testing.allocator.create(Client);
        errdefer testing.allocator.destroy(daemon.client);

        var host_buffer: [64]u8 = undefined;
        const port = daemon.server.socket.address.getPort();
        const host = try std.mem.print(&host_buffer, "tcp://127.0.0.1:{d}", .{port});

        try daemon.client.init(testing.io, &.{
            .docker_config = null,
            .docker_context = null,
            .docker_host = host,
            .docker_tls_verify = null,
            .home = "/nonexistent/docker-zig",
        });

        daemon.capture = .empty;
        daemon.response = "";
        daemon.serving = null;
        daemon.websocket = false;

        assert(port > 0);
        assert(daemon.client.phase == .idle);

        return daemon;
    }

    fn destroy(daemon: *Daemon) void {
        assert(daemon.capture.count <= capture_bytes_max);
        assert(daemon.response.len <= std.math.maxInt(u32));

        if (daemon.serving) |*serving| {
            serving.cancel(testing.io) catch |err| switch (err) {
                error.Canceled => {},
                else => |other| std.debug.print("the daemon did not accept: {t}\n", .{other}),
            };
        }

        daemon.client.connection.close(testing.io);
        daemon.server.deinit(testing.io);
        testing.allocator.destroy(daemon.client);
        testing.allocator.destroy(daemon);
    }

    fn serve(daemon: *Daemon, response: []const u8) std.Io.ConcurrentError!void {
        assert(response.len <= std.math.maxInt(u32));
        assert(daemon.serving == null);

        daemon.capture = .empty;
        daemon.response = response;
        daemon.serving = try testing.io.concurrent(connection_serve, .{daemon});
    }

    fn join(daemon: *Daemon) !void {
        assert(daemon.capture.count <= capture_bytes_max);

        var serving = daemon.serving orelse return error.TestNotServing;

        daemon.serving = null;

        try serving.await(testing.io);
    }

    fn connection_serve(daemon: *Daemon) std.Io.net.Server.AcceptError!void {
        assert(daemon.capture.count == 0);
        assert(daemon.reader_buffer.len == reader_bytes);

        const io = testing.io;
        const connection = try daemon.server.accept(io);
        defer connection.close(io);

        daemon.exchange(&connection) catch |err| switch (err) {
            error.ExchangeFailed => return,
        };
    }

    fn exchange(
        daemon: *Daemon,
        connection: *const std.Io.net.Stream,
    ) error{ExchangeFailed}!void {
        assert(daemon.capture.count == 0);
        assert(daemon.writer_buffer.len == writer_bytes);

        const io = testing.io;

        var reader = connection.reader(io, &daemon.reader_buffer);
        var writer = connection.writer(io, &daemon.writer_buffer);

        daemon.head_capture(&reader.interface) catch return error.ExchangeFailed;
        daemon.response_write(&writer.interface) catch return error.ExchangeFailed;
        connection.shutdown(io, .send) catch return error.ExchangeFailed;
        daemon.rest_capture(&reader.interface);
    }

    fn head_capture(daemon: *Daemon, reader: *std.Io.Reader) !void {
        assert(daemon.capture.count == 0);
        assert(reader.buffer.len == reader_bytes);

        for (0..head_line_count_max) |_| {
            const line = try reader.takeDelimiterInclusive('\n');

            try daemon.capture.push_slice(line);

            if (std.mem.eql(u8, line, "\r\n")) return;
        }

        return error.HeadTooLong;
    }

    fn response_write(daemon: *Daemon, writer: *std.Io.Writer) !void {
        assert(daemon.capture.count > 0);
        assert(writer.buffer.len == writer_bytes);

        if (daemon.websocket) try websocket_accept_write(daemon.capture.slice(), writer);

        try writer.writeAll(daemon.response);
        try writer.flush();
    }

    fn rest_capture(daemon: *Daemon, reader: *std.Io.Reader) void {
        assert(daemon.capture.count > 0);
        assert(daemon.capture.count <= capture_bytes_max);

        const count = reader.readSliceShort(
            daemon.capture.slice_unused(),
        ) catch |err| switch (err) {
            error.ReadFailed => return,
        };

        daemon.capture.resize_assume_capacity(daemon.capture.count + @as(u32, @intCast(count)));
    }

    fn request(daemon: *const Daemon) error{TestHeadMissing}![]const u8 {
        assert(daemon.capture.count <= capture_bytes_max);

        const captured = daemon.capture.slice();
        const end = std.mem.find(u8, captured, "\r\n\r\n") orelse return error.TestHeadMissing;

        assert(end + 4 <= captured.len);

        return captured[0 .. end + 4];
    }

    fn body(daemon: *const Daemon) error{TestHeadMissing}![]const u8 {
        assert(daemon.capture.count <= capture_bytes_max);

        const head = try daemon.request();
        return daemon.capture.slice()[head.len..];
    }
};

const FailureCase = struct {
    expected: client_module.Error,
    message: []const u8,
    response: []const u8,
};

const HeadCase = struct {
    expected: client_module.Error,
    response: []const u8,
};

fn status_of(response: []const u8) !u16 {
    assert(response.len >= 12);
    assert(std.mem.startsWith(u8, response, "HTTP/1.1 "));

    return std.fmt.parseInt(u16, response[9..12], 10);
}

fn image_create_open(client: *Client) !stream.MessageStreamType(model.CreateImageInfo) {
    assert(client.phase == .idle);
    assert(client.connection == .closed);

    const query: api.ImageCreateQuery = .{ .from_image = "alpine" };
    return api.image_create(client, &query, &.{}, &Upload.none);
}

const ClientFrame = struct {
    length: u32,
    opcode: u8,
    payload: [125]u8,
};

fn client_frame_take(bytes: []const u8, frame: *ClientFrame) !u32 {
    assert(bytes.len > 0);
    assert(frame.payload.len == 125);

    if (bytes.len < 6) return error.TestFrameShort;
    if (bytes[0] & 0xf0 != 0x80) return error.TestFrameFlags;
    if (bytes[1] & 0x80 == 0) return error.TestFrameUnmasked;
    if (bytes[1] & 0x7f > 125) return error.TestFrameLong;

    frame.length = bytes[1] & 0x7f;
    frame.opcode = bytes[0] & 0x0f;

    if (bytes.len < 6 + frame.length) return error.TestFrameShort;

    for (0..frame.length) |index| frame.payload[index] = bytes[6 + index] ^ bytes[2 + index % 4];

    const result = 6 + frame.length;

    assert(result <= bytes.len);

    return result;
}

fn chunks_join(chunked: []const u8, target: []u8) ![]const u8 {
    assert(chunked.len > 0);
    assert(target.len > 0);

    var reader: std.Io.Reader = .fixed(chunked);
    var length: u32 = 0;

    for (0..chunked.len) |_| {
        const size_line = try reader.takeDelimiterInclusive('\n');
        const size = try std.fmt.parseInt(u32, std.mem.trimEnd(u8, size_line, "\r\n"), 16);
        if (size == 0) break;

        try reader.readSliceAll(target[length..][0..size]);

        const separator = try reader.takeArray(2);

        try testing.expectEqualStrings("\r\n", separator);

        length += size;
    } else return error.TestChunksEndless;

    const ending = try reader.takeArray(2);

    try testing.expectEqualStrings("\r\n", ending);
    try testing.expectEqual(@as(usize, 0), reader.bufferedLen());

    return target[0..length];
}

fn response_sized(buffer: []u8, framing: Framing, body_length: u32) ![]const u8 {
    assert(buffer.len >= body_length + 128);
    assert(body_length > 0);

    var writer: std.Io.Writer = .fixed(buffer);

    switch (framing) {
        .chunked => {
            try writer.print("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n", .{});
            try writer.print("{x}\r\n", .{body_length});
        },
        .length => {
            try writer.print("HTTP/1.1 200 OK\r\nContent-Length: {d}\r\n\r\n", .{body_length});
        },
    }

    try writer.splatByteAll('x', body_length);

    if (framing == .chunked) try writer.writeAll("\r\n0\r\n\r\n");

    return writer.buffered();
}

fn websocket_accept_write(head: []const u8, writer: *std.Io.Writer) !void {
    assert(head.len > 0);
    assert(writer.buffer.len > 0);

    const name = "Sec-WebSocket-Key: ";
    const start = (std.mem.find(u8, head, name) orelse return error.KeyMissing) + name.len;
    const end = std.mem.findPos(u8, head, start, "\r\n") orelse return error.KeyMissing;
    var hash = std.crypto.hash.Sha1.init(sha1_options);
    var accept: [28]u8 = undefined;

    hash.update(head[start..end]);
    hash.update("258EAFA5-E914-47DA-95CA-C5AB0DC85B11");

    const encoded = std.base64.standard.Encoder.encode(&accept, &hash.finalResult());

    try writer.print(
        "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" ++
            "Sec-WebSocket-Accept: {s}\r\n\r\n",
        .{encoded},
    );
}

fn upgrade_refused_expect(result: anytype) !void {
    comptime assert(@typeInfo(@TypeOf(result)) == .error_union);

    if (result) |_| {
        return error.TestUnexpectedResult;
    } else |err| {
        try testing.expectEqual(error.UpgradeRefused, err);
    }
}

test "a ping reads the daemon's identity from the head and negotiates the version" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const client = daemon.client;
    var ping: client_module.Ping = undefined;

    try daemon.serve("HTTP/1.1 200 OK\r\nApi-Version: 1.47\r\n" ++
        "Builder-Version: 2\r\nDocker-Experimental: true\r\nOstype: linux\r\n" ++
        "Swarm: inactive\r\nContent-Type: text/plain; charset=utf-8\r\n" ++
        "Content-Length: 2\r\n\r\nOK");

    try api.system_ping(client, &ping);
    try daemon.join();
    try testing.expectStringStartsWith(try daemon.request(), "GET /_ping HTTP/1.1\r\nHost: 127.");
    try testing.expectEqualStrings("1.47", ping.api_version.slice());
    try testing.expectEqualStrings("2", ping.builder_version.slice());
    try testing.expectEqualStrings("linux", ping.os_type.slice());
    try testing.expectEqualStrings("inactive", ping.swarm.slice());
    try testing.expect(ping.experimental);
    try client.version_negotiate(&ping);

    var containers: []const model.ContainerSummary = undefined;

    try daemon.serve("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n[]");
    try api.container_list(client, &.{}, &containers);
    try daemon.join();
    try testing.expectStringStartsWith(try daemon.request(), "GET /v1.47/containers/json HTTP/1.1");
    try testing.expectEqual(@as(usize, 0), containers.len);
}

test "a request over tcp allocates nothing after init" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    var counter: std.testing.FailingAllocator = .init(testing.allocator, .{
        .fail_index = std.math.maxInt(u32),
        .resize_fail_index = std.math.maxInt(u32),
    });

    var threaded: std.Io.Threaded = .init(counter.allocator(), .{
        .argv0 = .empty,
        .async_limit = null,
        .concurrent_limit = .unlimited,
        .disable_memory_mapping = false,
        .environ = .empty,
        .stack_size = std.Thread.SpawnConfig.default_stack_size,
    });

    defer threaded.deinit();

    var host_buffer: [64]u8 = undefined;
    const port = daemon.server.socket.address.getPort();
    const host = try std.mem.print(&host_buffer, "tcp://127.0.0.1:{d}", .{port});

    try daemon.client.init(threaded.io(), &.{
        .docker_config = null,
        .docker_context = null,
        .docker_host = host,
        .docker_tls_verify = null,
        .home = "/nonexistent/docker-zig",
    });

    const allocation_count = counter.allocations;
    var ping: client_module.Ping = undefined;

    try daemon.serve("HTTP/1.1 200 OK\r\nApi-Version: 1.47\r\nContent-Length: 2\r\n\r\nOK");
    try api.system_ping(daemon.client, &ping);
    try daemon.join();
    try testing.expectEqual(allocation_count, counter.allocations);
}

test "a failure status names its error and carries the daemon's message" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const client = daemon.client;
    const long: [client_module.diagnostic_bytes_max + 100]u8 = @splat('m');
    var inspected: model.ContainerInspectResponse = undefined;

    const cases = [_]FailureCase{
        .{
            .expected = error.NotFound,
            .message = "No such container: web",
            .response = "HTTP/1.1 404 Not Found\r\nContent-Type: application/json\r\n" ++
                "Content-Length: 36\r\n\r\n{\"message\":\"No such container: web\"}",
        },
        .{
            .expected = error.ServerError,
            .message = "plain failure",
            .response = "HTTP/1.1 500 Internal Server Error\r\nContent-Length: 18\r\n\r\n" ++
                "  plain failure\r\n ",
        },
        .{
            .expected = error.Conflict,
            .message = long[0..client_module.diagnostic_bytes_max],
            .response = "HTTP/1.1 409 Conflict\r\n\r\n{\"message\":\"" ++ long ++ "\"}",
        },
        .{
            .expected = error.StatusUnexpected,
            .message = "",
            .response = "HTTP/1.1 418 Teapot\r\n\r\n",
        },
    };

    for (&cases) |*case| {
        try daemon.serve(case.response);

        const result = api.container_inspect(client, "web", &.{}, &inspected);

        try testing.expectError(case.expected, result);
        try daemon.join();
        try testing.expectEqual(client_module.Phase.idle, client.phase);
        try testing.expectEqualStrings(case.message, client.diagnostic.message.slice());
        try testing.expectEqual(try status_of(case.response), client.diagnostic.status);
    }
}

test "no content, an empty body, or a null body yields the default result" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const responses = [_][]const u8{
        "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n",
        "HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n",
        "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n",
        "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nnull",
        "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nnull\n\r\n0\r\n\r\n",
    };

    for (responses) |response| {
        var containers: []const model.ContainerSummary = &.{.{}};

        try daemon.serve(response);
        try api.container_list(daemon.client, &.{}, &containers);
        try daemon.join();
        try testing.expectEqual(@as(usize, 0), containers.len);
    }
}

test "a body that does not decode leaves the position of the failure in the diagnostic" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const client = daemon.client;
    var containers: []const model.ContainerSummary = undefined;

    try daemon.serve("HTTP/1.1 200 OK\r\nContent-Length: 12\r\n\r\n[{\"Id\":\n 7}]");

    const refused = api.container_list(client, &.{}, &containers);

    try testing.expectError(error.ResponseInvalid, refused);
    try daemon.join();
    const position: ?json.Position = .{ .column = 2, .line = 2 };

    try testing.expectEqual(position, client.diagnostic.position);

    try daemon.serve("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n[]");
    try api.container_list(client, &.{}, &containers);
    try daemon.join();
    try testing.expectEqual(@as(?json.Position, null), client.diagnostic.position);
}

test "a chunked body is decoded across chunk boundaries that split its tokens" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    var containers: []const model.ContainerSummary = undefined;

    try daemon.serve("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n" ++
        "3\r\n[{\"\r\n7\r\nId\":\"ab\r\n11\r\nc\",\"Names\":[\"/web\r\n4\r\n\"]}]\r\n0\r\n\r\n");

    try api.container_list(daemon.client, &.{}, &containers);
    try daemon.join();
    try testing.expectEqual(@as(usize, 1), containers.len);
    try testing.expectEqualStrings("abc", containers[0].id.?);
    try testing.expectEqualStrings("/web", containers[0].names.?[0]);
}

test "a body at the limit is read whole and one byte more is refused" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const limit = client_module.body_response_bytes_max;
    const buffer = try testing.allocator.alloc(u8, limit + 256);
    defer testing.allocator.free(buffer);

    for ([_]Framing{ .length, .chunked }) |framing| {
        try daemon.serve(try response_sized(buffer, framing, limit));
        try api.container_start(daemon.client, "web", &.{});
        try daemon.join();

        try daemon.serve(try response_sized(buffer, framing, limit + 1));

        const started = api.container_start(daemon.client, "web", &.{});

        try testing.expectError(error.ResponseTooLarge, started);
        try daemon.join();
        try testing.expectEqual(client_module.Phase.idle, daemon.client.phase);
    }
}

test "a body cut short of its length is an error rather than a clean end" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const client = daemon.client;
    const short = "HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\n[]";
    const chunked = "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n2\r\n[]\r\n";
    var containers: []const model.ContainerSummary = undefined;

    for ([_][]const u8{ short, chunked }) |response| {
        try daemon.serve(response);
        try testing.expectError(error.ReadFailed, api.container_list(client, &.{}, &containers));
        try daemon.join();

        try daemon.serve(response);
        try testing.expectError(error.ReadFailed, api.container_start(client, "web", &.{}));
        try daemon.join();

        try daemon.serve(response);

        var bytes = try api.container_export(client, "web");
        var buffer: [64]u8 = undefined;

        try testing.expectEqual(@as(u32, 2), try bytes.read(&buffer));
        try testing.expectError(error.ReadFailed, bytes.read(&buffer));

        bytes.close();

        try daemon.join();
    }
}

test "a head that is oversized, malformed, or missing is refused and the client stays usable" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const filler = try testing.allocator.alloc(u8, http.head_bytes_max + 64);
    defer testing.allocator.free(filler);

    @memcpy(filler[0..23], "HTTP/1.1 200 OK\r\nX-Pad:");
    @memset(filler[23..], 'p');

    const cases = [_]HeadCase{
        .{ .expected = error.ResponseTooLarge, .response = filler },
        .{
            .expected = error.ResponseInvalid,
            .response = "HTTP/1.1 200 OK\r\nContent-Length: +2\r\n\r\n[]",
        },
        .{ .expected = error.ResponseInvalid, .response = "SSH-2.0-OpenSSH\r\n\r\n" },
        .{ .expected = error.ReadFailed, .response = "HTTP/1.1 200 OK\r\n" },
        .{ .expected = error.ReadFailed, .response = "" },
    };

    for (&cases) |*case| {
        try daemon.serve(case.response);
        try testing.expectError(case.expected, api.container_start(daemon.client, "web", &.{}));
        try daemon.join();
        try testing.expectEqual(client_module.Phase.idle, daemon.client.phase);

        try daemon.serve("HTTP/1.1 204 No Content\r\n\r\n");
        try api.container_start(daemon.client, "web", &.{});
        try daemon.join();
    }
}

test "path statistics are decoded from their header and a malformed one is refused" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const statistics = "{\"name\":\"hello.txt\",\"size\":19,\"mode\":420," ++
        "\"mtime\":\"2026-01-01T00:00:00Z\",\"linkTarget\":\"\"}";

    var encoded: [std.base64.standard.Encoder.calcSize(statistics.len)]u8 = undefined;
    var head_buffer: [256]u8 = undefined;
    var stat: client_module.PathStat = undefined;
    const query: api.ContainerArchiveInformationQuery = .{ .path = "/tmp/hello.txt" };

    const response = try std.mem.print(
        &head_buffer,
        "HTTP/1.1 200 OK\r\nX-Docker-Container-Path-Stat: {s}\r\nContent-Length: 4\r\n\r\n",
        .{std.base64.standard.Encoder.encode(&encoded, statistics)},
    );

    try daemon.serve(response);
    try api.container_archive_information(daemon.client, "web", &query, &stat);
    try daemon.join();
    try testing.expectStringStartsWith(try daemon.request(), "HEAD /v1.55/containers/web/archive");
    try testing.expectEqualStrings("hello.txt", stat.name.?);
    try testing.expectEqual(@as(?i64, 19), stat.size);
    try testing.expectEqual(@as(?u32, 420), stat.mode);

    const refusals = [_][]const u8{
        "HTTP/1.1 200 OK\r\n\r\n",
        "HTTP/1.1 200 OK\r\nX-Docker-Container-Path-Stat: !!!!\r\n\r\n",
        "HTTP/1.1 200 OK\r\nX-Docker-Container-Path-Stat: bm90IGpzb24=\r\n\r\n",
    };

    for (refusals) |refusal| {
        try daemon.serve(refusal);

        const informed = api.container_archive_information(daemon.client, "web", &query, &stat);

        try testing.expectError(error.ResponseInvalid, informed);
        try daemon.join();
    }
}

test "a websocket answers pings, skips pongs, and echoes the close that ends it" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    var buffer: [64]u8 = undefined;

    daemon.websocket = true;

    const frames_sent = "\x89\x02hi" ++ "\x8a\x01x" ++ "\x81\x05hello" ++ "\x88\x02\x03\xe8";

    try daemon.serve(frames_sent);

    var socket = try api.container_attach_websocket(daemon.client, "web", &.{});
    const message = (try socket.message_next(&buffer)).message;

    try testing.expectEqualStrings("hello", message.bytes);
    try testing.expectEqual(stream.WebSocket.Opcode.text, message.opcode);
    const end = try socket.message_next(&buffer);

    try testing.expectEqual(stream.WebSocket.Next.end, end);

    socket.close();

    try daemon.join();

    const frames = try daemon.body();
    var frame: ClientFrame = undefined;
    const pong_length = try client_frame_take(frames, &frame);

    try testing.expectEqual(@as(u8, 0x0a), frame.opcode);
    try testing.expectEqualStrings("hi", frame.payload[0..frame.length]);

    const close_length = try client_frame_take(frames[pong_length..], &frame);

    try testing.expectEqual(@as(u8, 0x08), frame.opcode);
    try testing.expectEqualStrings("\x03\xe8", frame.payload[0..frame.length]);
    try testing.expectEqual(frames.len, pong_length + close_length);
}

test "control frames up to the limit are answered and one more is refused" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const ping = "\x89\x00";
    const text = "\x81\x02ok";
    var response: [(stream.websocket_control_count_max + 1) * ping.len + text.len]u8 = undefined;
    var buffer: [64]u8 = undefined;

    daemon.websocket = true;

    const counts = [_]u32{
        stream.websocket_control_count_max,
        stream.websocket_control_count_max + 1,
    };

    for (counts) |count| {
        for (0..count) |index| @memcpy(response[index * ping.len ..][0..ping.len], ping);

        @memcpy(response[count * ping.len ..][0..text.len], text);

        try daemon.serve(response[0 .. count * ping.len + text.len]);

        var socket = try api.container_attach_websocket(daemon.client, "web", &.{});
        const next = socket.message_next(&buffer);

        socket.close();

        try daemon.join();

        if (count > stream.websocket_control_count_max) {
            try testing.expectError(error.ResponseInvalid, next);
        } else {
            try testing.expectEqualStrings("ok", (try next).message.bytes);
        }
    }
}

test "a websocket upgrade whose accept key does not match is refused" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const responses = [_][]const u8{
        "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" ++
            "Sec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=\r\n\r\n",
        "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n\r\n",
        "HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n",
    };

    for (responses) |response| {
        try daemon.serve(response);

        const attached = api.container_attach_websocket(daemon.client, "web", &.{});

        try upgrade_refused_expect(attached);
        try daemon.join();
        try testing.expectEqual(client_module.Phase.idle, daemon.client.phase);
    }
}

test "a hijacked stream needs the daemon to switch protocols" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    var buffer: [64]u8 = undefined;

    try daemon.serve("HTTP/1.1 101 UPGRADED\r\nConnection: Upgrade\r\n" ++
        "Upgrade: tcp\r\nContent-Type: application/vnd.docker.multiplexed-stream\r\n\r\n" ++
        "\x02\x00\x00\x00\x00\x00\x00\x03err\x01\x00\x00\x00\x00\x00\x00\x03out");

    var hijack = try api.container_attach(daemon.client, "web", &.{ .stdout = true });
    const first = (try hijack.next(&buffer)).frame;

    try testing.expectEqualStrings("err", first.bytes);
    try testing.expectEqual(stream.Frame.Kind.stderr, first.kind);

    const second = (try hijack.next(&buffer)).frame;
    const last = try hijack.next(&buffer);

    try testing.expectEqualStrings("out", second.bytes);
    try testing.expectEqual(stream.Frame.Next.end, last);

    hijack.close();

    try daemon.join();

    const attach_line = "POST /v1.55/containers/web/attach?stdout=1 HTTP/1.1";

    try testing.expectStringStartsWith(try daemon.request(), attach_line);

    try daemon.serve("HTTP/1.1 204 No Content\r\n\r\n");
    try upgrade_refused_expect(api.container_attach(daemon.client, "web", &.{}));
    try daemon.join();
    try testing.expectEqual(client_module.Phase.idle, daemon.client.phase);
}

test "a message stream skips blank lines up to the limit and one more is refused" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const head = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n";
    const line = "{\"status\":\"done\"}\n";
    var response: [head.len + stream.line_blank_count_max + 1 + line.len]u8 = undefined;
    var message: model.CreateImageInfo = undefined;

    for ([_]u32{ stream.line_blank_count_max, stream.line_blank_count_max + 1 }) |blank_count| {
        @memcpy(response[0..head.len], head);
        @memset(response[head.len..][0..blank_count], '\n');
        @memcpy(response[head.len + blank_count ..][0..line.len], line);

        try daemon.serve(response[0 .. head.len + blank_count + line.len]);

        var messages = try image_create_open(daemon.client);
        const next = messages.next(&message);

        messages.close();

        try daemon.join();

        if (blank_count > stream.line_blank_count_max) {
            try testing.expectError(error.ResponseInvalid, next);
        } else {
            try testing.expect(try next);
            try testing.expectEqualStrings("done", message.status.?);
        }
    }
}

test "a message stream trims record separators and raises a reported error" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const client = daemon.client;
    var message: model.CreateImageInfo = undefined;

    try daemon.serve("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n" ++
        "1b\r\n\x1e{\"status\":\"Pulling\"}\r\n \t\r\n\r\n" ++
        "31\r\n{\"errorDetail\":{\"message\":\"pull access denied\"}}\n\r\n0\r\n\r\n");

    var messages = try image_create_open(client);
    const pulling = try messages.next(&message);

    try testing.expect(pulling);
    try testing.expectEqualStrings("Pulling", message.status.?);

    const failed = messages.next(&message);

    try testing.expectError(error.StreamFailed, failed);
    try testing.expectEqualStrings("pull access denied", client.diagnostic.message.slice());
    try testing.expectEqual(@as(u16, 200), client.diagnostic.status);

    const ended = try messages.next(&message);

    try testing.expect(!ended);

    messages.close();

    try daemon.join();

    try daemon.serve("HTTP/1.1 200 OK\r\n\r\n{\"status\": \n");

    var broken = try image_create_open(client);
    const next = broken.next(&message);

    broken.close();

    try testing.expectError(error.ResponseInvalid, next);
    try daemon.join();
}

test "an upload is sent whole at its declared length or chunked when the length is unknown" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const client = daemon.client;
    const query: api.ContainerArchivePutQuery = .{ .path = "/tmp" };
    const response = "HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n";
    const large = try testing.allocator.alloc(u8, client_module.upload_chunk_bytes * 2 + 7);
    defer testing.allocator.free(large);

    const joined = try testing.allocator.alloc(u8, large.len);
    defer testing.allocator.free(joined);

    for (large, 0..) |*byte, index| byte.* = @truncate(index *% 31);

    var declared_reader: std.Io.Reader = .fixed("hello");
    const upload_declared = Upload{ .content_length = 5, .reader = &declared_reader };

    try daemon.serve(response);
    try api.container_archive_put(client, "web", &query, &upload_declared);
    try daemon.join();
    try testing.expect(std.mem.find(u8, try daemon.request(), "\r\nContent-Length: 5\r\n") != null);
    try testing.expectEqualStrings("hello", try daemon.body());

    var unknown_reader: std.Io.Reader = .fixed(large);
    const upload_unknown = Upload{ .content_length = null, .reader = &unknown_reader };
    const chunked_header = "\r\nTransfer-Encoding: chunked\r\n";

    try daemon.serve(response);
    try api.container_archive_put(client, "web", &query, &upload_unknown);
    try daemon.join();
    try testing.expect(std.mem.find(u8, try daemon.request(), chunked_header) != null);
    try testing.expectEqualSlices(u8, large, try chunks_join(try daemon.body(), joined));
}

test "an upload that runs short of or past its declared length is refused" {
    const daemon = try Daemon.create();
    defer daemon.destroy();

    const query: api.ContainerArchivePutQuery = .{ .path = "/tmp" };

    for ([_]u64{ 6, 4 }) |content_length| {
        var reader: std.Io.Reader = .fixed("hello");
        const upload = Upload{ .content_length = content_length, .reader = &reader };

        try daemon.serve("HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n");

        const put = api.container_archive_put(daemon.client, "web", &query, &upload);

        try testing.expectError(error.UploadInvalid, put);
        try daemon.join();
        try testing.expectEqual(client_module.Phase.idle, daemon.client.phase);
    }
}
