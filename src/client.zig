const std = @import("std");

const bounded = @import("bounded");
const host_module = @import("host.zig");
const http = @import("http.zig");
const json = @import("json");
const model = @import("model.zig");
const query_module = @import("query.zig");
const stream = @import("stream.zig");
const transport = @import("transport.zig");

const assert = std.debug.assert;

const ByteStream = stream.ByteStream;
const FrameStream = stream.FrameStream;
const Hijack = stream.Hijack;
const Host = host_module.Host;
const MessageStreamType = stream.MessageStreamType;
const Region = json.Region;
const Version = http.Version;
const WebSocket = stream.WebSocket;

pub const api_version_default: Version = .{ .major = 1, .minor = 55 };
pub const api_version_min: Version = .{ .major = 1, .minor = 44 };
pub const body_request_bytes_max: u32 = 4 * 1024 * 1024;
pub const body_response_bytes_max: u32 = 16 * 1024 * 1024;
pub const diagnostic_bytes_max: u32 = 4 * 1024;
pub const message_bytes_max: u32 = 4 * 1024 * 1024;
pub const region_bytes_max: u32 = 16 * 1024 * 1024;
pub const registry_configuration_count_max: u32 = 64;
pub const scratch_bytes: u32 = 128 * 1024;
pub const scratch_half_bytes: u32 = @divExact(scratch_bytes, 2);
pub const socket_read_bytes: u32 = 1024 * 1024;
pub const socket_write_bytes: u32 = 64 * 1024;
pub const upload_chunk_bytes: u32 = 64 * 1024;
pub const upload_chunk_count_max: u32 = 1 << 24;
pub const version = "0.1.0";
const decode_options: json.DecodeOptions = .{ .diagnostic = null, .unknown_members = .ignored };
const host_header_local = "api.moby.localhost";
const sha1_options: std.crypto.hash.Sha1.Options = .{};
const user_agent = "docker-zig/" ++ version;

comptime {
    assert(socket_read_bytes > http.head_bytes_max);
    assert(upload_chunk_bytes <= message_bytes_max);
    assert(api_version_min.order(&api_version_default) == .lt);
    assert(host_module.file_bytes_max < body_response_bytes_max);
}

pub const CapacityError = error{
    PathTooLong,
    RequestTooLarge,
    ResponseTooLarge,
};

pub const DaemonError = error{
    BadRequest,
    Conflict,
    Forbidden,
    NotAcceptable,
    NotFound,
    NotImplemented,
    ResponseInvalid,
    ServerError,
    StatusUnexpected,
    Unauthorized,
    Unavailable,
    UpgradeRefused,
};

pub const SettingsError = error{
    ConfigurationInvalid,
    ContextInvalid,
    ContextMissing,
    HostInvalid,
    RequestInvalid,
    TransportUnsupported,
    UploadInvalid,
    VersionUnsupported,
};

pub const TransportError = error{
    Canceled,
    ConnectFailed,
    ReadFailed,
    StreamFailed,
    WriteFailed,
};

pub const Error = CapacityError || DaemonError || SettingsError || TransportError;

pub const Method = enum {
    delete,
    get,
    head,
    post,
    put,

    fn text(method: Method) []const u8 {
        const result = switch (method) {
            .delete => "DELETE",
            .get => "GET",
            .head => "HEAD",
            .post => "POST",
            .put => "PUT",
        };

        assert(result.len >= 3);

        return result;
    }
};

pub const Phase = enum {
    hijacked,
    idle,
    request,
    sent,
    streaming,
};

pub const Upgrade = enum {
    h2c,
    tcp,
};

pub const Upload = struct {
    content_length: ?u64,
    reader: *std.Io.Reader,

    pub const none: Upload = .{ .content_length = 0, .reader = std.Io.Reader.ending };
};

pub const Diagnostic = struct {
    message: bounded.ArrayType(u8, diagnostic_bytes_max),
    position: ?json.Position,
    status: u16,
};

pub const Ping = struct {
    api_version: http.Short,
    builder_version: http.Short,
    experimental: bool,
    os_type: http.Short,
    swarm: http.Short,
};

pub const PathStat = struct {
    link_target: ?[]const u8 = null,
    mode: ?u32 = null,
    modified: ?[]const u8 = null,
    name: ?[]const u8 = null,
    size: ?i64 = null,

    pub const json = .{
        .link_target = "linkTarget",
        .mode = "mode",
        .modified = "mtime",
        .name = "name",
        .size = "size",
    };
};

pub const Client = struct {
    addresses: transport.Addresses,
    api_version: Version,
    body_request: [body_request_bytes_max]u8,
    body_response: [body_response_bytes_max]u8,
    connection: transport.Connection,
    diagnostic: Diagnostic,
    head: http.Head,
    head_request: [http.head_bytes_max]u8,
    head_writer: std.Io.Writer,
    host: Host,
    http_reader: std.http.Reader,
    io: std.Io,
    method: Method,
    phase: Phase,
    region: Region,
    region_buffer: [region_bytes_max]u8,
    request_line_open: bool,
    scratch: [scratch_bytes]u8,
    socket_read: [socket_read_bytes]u8,
    socket_write: [socket_write_bytes]u8,
    transfer: [message_bytes_max]u8,
    upgrade: ?Upgrade,
    websocket_key: [24]u8,
    websocket_requested: bool,

    pub fn init(client: *Client, io: std.Io, settings: *const host_module.Settings) Error!void {
        assert(settings.home.len > 0);
        assert(client.region_buffer.len == region_bytes_max);

        client.addresses = .empty;
        client.api_version = api_version_default;
        client.connection = .closed;
        client.diagnostic = .{ .message = .empty, .position = null, .status = 0 };
        client.head = .empty;
        client.io = io;
        client.method = .get;
        client.phase = .idle;
        client.region = .init(&client.region_buffer);
        client.request_line_open = false;
        client.upgrade = null;
        client.websocket_requested = false;

        const scratch = host_module.Scratch{
            .buffer = &client.body_response,
            .region = &client.region,
        };

        try host_module.resolve(io, settings, &client.host, &scratch);
        try transport.addresses_resolve(io, &client.host, &client.addresses);

        client.region.reset();

        assert(client.phase == .idle);
    }

    pub fn version_negotiate(client: *Client, ping: *const Ping) Error!void {
        assert(client.phase == .idle);
        assert(ping.api_version.count <= http.short_value_bytes_max);

        if (ping.api_version.count == 0) return;

        const daemon = try Version.parse(ping.api_version.slice());
        if (daemon.order(&api_version_min) == .lt) return error.VersionUnsupported;

        const daemon_older = daemon.order(&api_version_default) == .lt;

        client.api_version = if (daemon_older) daemon else api_version_default;

        assert(client.api_version.order(&api_version_min) != .lt);
    }

    pub fn request_open(
        client: *Client,
        method: Method,
        template: []const u8,
        values: []const []const u8,
    ) Error!void {
        assert(client.phase == .idle);
        assert(template.len > 0);
        assert(values.len == std.mem.countScalar(u8, template, '{'));

        try client.request_begin(method);
        errdefer client.request_abandon();

        client.head_writer.print("/v{d}.{d}", .{
            client.api_version.major,
            client.api_version.minor,
        }) catch return error.RequestTooLarge;

        try query_module.path_write(&client.head_writer, template, values);
    }

    pub fn request_open_unversioned(
        client: *Client,
        method: Method,
        template: []const u8,
    ) Error!void {
        assert(client.phase == .idle);
        assert(template.len > 0);

        try client.request_begin(method);
        errdefer client.request_abandon();

        try query_module.path_write(&client.head_writer, template, &.{});
    }

    fn request_begin(client: *Client, method: Method) Error!void {
        assert(client.phase == .idle);
        assert(client.connection == .closed);

        client.region.reset();
        client.diagnostic = .{ .message = .empty, .position = null, .status = 0 };
        client.head_writer = .fixed(&client.head_request);
        client.method = method;
        client.request_line_open = true;
        client.upgrade = null;
        client.websocket_requested = false;

        client.head_writer.print("{s} ", .{method.text()}) catch return error.RequestTooLarge;

        client.phase = .request;
    }

    fn request_abandon(client: *Client) void {
        assert(client.phase == .request);
        assert(client.connection == .closed);

        client.phase = .idle;
    }

    pub fn request_query(client: *Client, comptime Query: type, query: *const Query) Error!void {
        assert(client.phase == .request);
        assert(client.request_line_open);
        errdefer client.request_abandon();

        var target: query_module.Target = .init(&client.head_writer, &client.scratch);

        try query_module.write(Query, query, &target);
    }

    fn request_line_close(client: *Client) Error!void {
        assert(client.phase == .request);
        assert(client.head_writer.buffered().len > 0);

        if (!client.request_line_open) return;

        client.request_line_open = false;

        const writer = &client.head_writer;

        writer.writeAll(" HTTP/1.1\r\nHost: ") catch return error.RequestTooLarge;

        switch (client.host) {
            .pipe, .unix => writer.writeAll(host_header_local) catch return error.RequestTooLarge,
            .tcp => |*address| {
                const name = address.name.slice();
                const bracketed = std.mem.findScalar(u8, name, ':') != null;
                const open = if (bracketed) "[" else "";
                const close = if (bracketed) "]" else "";

                writer.print("{s}{s}{s}:{d}", .{ open, name, close, address.port }) catch {
                    return error.RequestTooLarge;
                };
            },
        }

        writer.print("\r\nUser-Agent: {s}\r\n", .{user_agent}) catch return error.RequestTooLarge;
    }

    pub fn request_authentication(
        client: *Client,
        configuration: *const model.AuthConfig,
    ) Error!void {
        assert(client.phase == .request);
        assert(client.scratch.len == scratch_bytes);
        errdefer client.request_abandon();

        try client.request_line_close();

        const buffer = client.scratch[0..scratch_half_bytes];
        const encoded = try query_module.json_encode(model.AuthConfig, buffer, configuration);
        if (std.mem.eql(u8, encoded, "{}")) return;

        try client.header_base64_write(.{ .name = "X-Registry-Auth", .value = encoded });
    }

    pub fn request_registry_configuration(
        client: *Client,
        configurations: []const json.EntryType(model.AuthConfig),
    ) Error!void {
        assert(client.phase == .request);
        assert(configurations.len <= registry_configuration_count_max);
        errdefer client.request_abandon();

        try client.request_line_close();

        if (configurations.len == 0) return;

        const encoded = try query_module.json_encode(
            []const json.EntryType(model.AuthConfig),
            client.scratch[0..scratch_half_bytes],
            &configurations,
        );

        try client.header_base64_write(.{ .name = "X-Registry-Config", .value = encoded });
    }

    fn header_base64_write(client: *Client, header: http.Header) Error!void {
        assert(header.name.len > 0);
        assert(header.value.len <= scratch_half_bytes);

        const encoder = std.base64.url_safe.Encoder;
        const target = client.scratch[scratch_half_bytes..];
        if (encoder.calcSize(header.value.len) > target.len) return error.RequestTooLarge;

        const encoded = encoder.encode(target, header.value);

        client.head_writer.print("{s}: {s}\r\n", .{ header.name, encoded }) catch {
            return error.RequestTooLarge;
        };
    }

    pub fn request_upgrade(client: *Client, upgrade: Upgrade) Error!void {
        assert(client.phase == .request);
        assert(client.upgrade == null);
        errdefer client.request_abandon();

        try client.request_line_close();

        client.head_writer.print("Connection: Upgrade\r\nUpgrade: {t}\r\n", .{upgrade}) catch {
            return error.RequestTooLarge;
        };

        client.upgrade = upgrade;
    }

    pub fn request_websocket(client: *Client) Error!void {
        assert(client.phase == .request);
        assert(!client.websocket_requested);
        errdefer client.request_abandon();

        try client.request_line_close();

        var nonce: [16]u8 = undefined;

        client.io.randomSecure(&nonce) catch return error.ConnectFailed;

        const key = std.base64.standard.Encoder.encode(&client.websocket_key, &nonce);

        assert(key.len == client.websocket_key.len);

        client.head_writer.print(
            "Connection: Upgrade\r\nUpgrade: websocket\r\nSec-WebSocket-Version: 13\r\n" ++
                "Sec-WebSocket-Key: {s}\r\n",
            .{key},
        ) catch return error.RequestTooLarge;

        client.websocket_requested = true;
    }

    pub fn request_send_empty(client: *Client) Error!void {
        assert(client.phase == .request);
        assert(client.connection == .closed);

        try client.request_head_complete();
        try client.connection_open();

        const writer = client.connection.writer();

        writer.writeAll(client.head_writer.buffered()) catch return client.send_failed();
        writer.flush() catch return client.send_failed();

        client.phase = .sent;
    }

    fn request_head_complete(client: *Client) Error!void {
        assert(client.phase == .request);
        assert(client.connection == .closed);
        errdefer client.request_abandon();

        try client.request_line_close();
        try client.head_finish();
    }

    pub fn request_send_json(client: *Client, comptime Body: type, body: *const Body) Error!void {
        assert(client.phase == .request);
        assert(client.connection == .closed);

        const content = try client.request_json_prepare(Body, body);

        try client.connection_open();

        const writer = client.connection.writer();

        writer.writeAll(client.head_writer.buffered()) catch return client.send_failed();
        writer.writeAll(content) catch return client.send_failed();
        writer.flush() catch return client.send_failed();

        client.phase = .sent;
    }

    fn request_json_prepare(
        client: *Client,
        comptime Body: type,
        body: *const Body,
    ) Error![]const u8 {
        assert(client.phase == .request);
        assert(client.connection == .closed);
        errdefer client.request_abandon();

        const content = try query_module.json_encode(Body, &client.body_request, body);

        try client.request_line_close();

        client.head_writer.print("Content-Type: application/json\r\nContent-Length: {d}\r\n", .{
            content.len,
        }) catch return error.RequestTooLarge;

        try client.head_finish();

        assert(content.len <= body_request_bytes_max);

        return content;
    }

    pub fn request_send_upload(client: *Client, upload: *const Upload) Error!void {
        assert(client.phase == .request);
        assert(client.connection == .closed);

        if (upload.content_length == 0) return client.request_send_empty();

        try client.request_upload_prepare(upload);
        try client.connection_open();

        client.connection.writer().writeAll(client.head_writer.buffered()) catch {
            return client.send_failed();
        };

        client.upload_stream(upload) catch |err| {
            client.connection_finish();

            return err;
        };

        client.phase = .sent;
    }

    fn request_upload_prepare(client: *Client, upload: *const Upload) Error!void {
        assert(client.phase == .request);
        assert(client.connection == .closed);
        errdefer client.request_abandon();

        try client.request_line_close();

        const writer = &client.head_writer;

        writer.writeAll("Content-Type: application/x-tar\r\n") catch return error.RequestTooLarge;

        if (upload.content_length) |length| {
            writer.print("Content-Length: {d}\r\n", .{length}) catch return error.RequestTooLarge;
        } else {
            writer.writeAll("Transfer-Encoding: chunked\r\n") catch return error.RequestTooLarge;
        }

        try client.head_finish();
    }

    fn upload_stream(client: *Client, upload: *const Upload) Error!void {
        assert(client.connection != .closed);
        assert(client.phase == .request);

        const writer = client.connection.writer();
        const chunk = client.transfer[0..upload_chunk_bytes];
        const chunked = upload.content_length == null;
        var sent: u64 = 0;

        for (0..upload_chunk_count_max) |_| {
            const count = upload.reader.readSliceShort(chunk) catch return error.ReadFailed;
            if (count == 0) break;
            if (chunked) writer.print("{x}\r\n", .{count}) catch return error.WriteFailed;

            writer.writeAll(chunk[0..count]) catch return error.WriteFailed;

            if (chunked) writer.writeAll("\r\n") catch return error.WriteFailed;

            sent += count;

            if (count < chunk.len) break;
        } else return error.UploadInvalid;

        if (chunked) writer.writeAll("0\r\n\r\n") catch return error.WriteFailed;

        if (upload.content_length) |length| {
            if (sent != length) return error.UploadInvalid;
        }

        writer.flush() catch return error.WriteFailed;
    }

    fn head_finish(client: *Client) Error!void {
        assert(client.phase == .request);
        assert(!client.request_line_open);

        const writer = &client.head_writer;

        if (client.upgrade == null) {
            if (!client.websocket_requested) {
                writer.writeAll("Connection: close\r\n") catch return error.RequestTooLarge;
            }
        }

        writer.writeAll("\r\n") catch return error.RequestTooLarge;

        assert(std.mem.endsWith(u8, writer.buffered(), "\r\n\r\n"));
    }

    fn connection_open(client: *Client) Error!void {
        assert(client.connection == .closed);
        assert(client.phase == .request);

        const addresses = client.addresses.slice();

        const buffers: transport.Buffers = .{
            .read = &client.socket_read,
            .write = &client.socket_write,
        };

        client.connection.open(client.io, &client.host, addresses, &buffers) catch |err| {
            client.phase = .idle;

            return err;
        };
    }

    fn send_failed(client: *Client) Error {
        assert(client.connection != .closed);
        assert(client.phase == .request);

        client.connection_finish();

        return error.WriteFailed;
    }

    fn connection_finish(client: *Client) void {
        assert(client.phase != .idle);
        assert(client.socket_read.len == socket_read_bytes);

        client.connection.close(client.io);
        client.phase = .idle;
    }

    pub fn stream_close(client: *Client) void {
        assert(client.phase == .streaming or client.phase == .hijacked);
        assert(client.connection != .closed);

        client.connection_finish();
    }

    fn response_head(client: *Client) Error!void {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        client.http_reader = .{
            .in = client.connection.reader(),
            .interface = undefined,
            .max_head_len = http.head_bytes_max,
            .side = .response,
            .state = .ready,
        };

        const text = client.http_reader.receiveHead() catch |err| {
            client.connection_finish();

            return switch (err) {
                error.HttpHeadersOversize => error.ResponseTooLarge,
                error.HttpConnectionClosing, error.HttpRequestTruncated => error.ReadFailed,
                error.ReadFailed => error.ReadFailed,
            };
        };

        http.head_parse(text, &client.head) catch |err| {
            client.connection_finish();

            return err;
        };

        if (!client.head.success()) return client.failure_record();

        assert(client.head.status >= 100);
    }

    fn failure_record(client: *Client) Error {
        assert(!client.head.success());
        assert(client.phase == .sent);

        const status = client.head.status;

        const body = client.body_read() catch |err| switch (err) {
            error.ReadFailed, error.ResponseTooLarge => "",
        };

        client.diagnostic.status = status;

        client.diagnostic_message(body);
        client.connection_finish();

        return status_error(status);
    }

    fn diagnostic_message(client: *Client, body: []const u8) void {
        assert(body.len <= body_response_bytes_max);
        assert(client.diagnostic.message.count == 0);

        const text = client.message_of(body);
        const length = @min(text.len, diagnostic_bytes_max);

        client.diagnostic.message.push_slice_assume_capacity(text[0..length]);
    }

    fn message_of(client: *Client, body: []const u8) []const u8 {
        assert(body.len <= body_response_bytes_max);
        assert(client.region.used <= client.region.buffer.len);

        const trimmed = std.mem.trim(u8, body, " \r\n");
        if (trimmed.len == 0) return trimmed;

        var response: model.ErrorResponse = undefined;

        json.decode(model.ErrorResponse, &client.region, trimmed, &response, decode_options) catch {
            return trimmed;
        };

        return response.message orelse trimmed;
    }

    fn body_reader(client: *Client) *std.Io.Reader {
        assert(client.phase == .sent);
        assert(client.http_reader.state == .received_head);

        const encoding: std.http.TransferEncoding = if (client.head.chunked) .chunked else .none;
        const length = client.head.content_length;

        return client.http_reader.bodyReader(&client.transfer, encoding, length);
    }

    fn body_absent(client: *const Client) bool {
        assert(client.head.status >= 100);
        assert(client.phase == .sent);

        if (client.method == .head) return true;
        if (client.head.status == 204) return true;
        if (client.head.status == 304) return true;
        return client.head.status < 200;
    }

    fn body_read(client: *Client) error{ ReadFailed, ResponseTooLarge }![]const u8 {
        assert(client.phase == .sent);
        assert(client.body_response.len == body_response_bytes_max);

        if (client.body_absent()) return "";

        const reader = client.body_reader();
        const length = reader.readSliceShort(&client.body_response) catch return error.ReadFailed;

        if (length == client.body_response.len) {
            if (reader.fill(1)) |_| {
                return error.ResponseTooLarge;
            } else |err| switch (err) {
                error.EndOfStream => {},
                error.ReadFailed => return error.ReadFailed,
            }
        }

        try client.body_end_check();

        assert(length <= client.body_response.len);

        return client.body_response[0..length];
    }

    pub fn body_end_check(client: *const Client) error{ReadFailed}!void {
        assert(client.phase == .sent or client.phase == .streaming);
        assert(client.connection != .closed);

        if (client.http_reader.state == .body_remaining_content_length) return error.ReadFailed;
    }

    pub fn response_json(client: *Client, comptime Result: type, result: *Result) Error!void {
        assert(client.phase == .sent);
        assert(client.region.used == 0);

        try client.response_head();

        const body = client.body_read() catch |err| {
            client.connection_finish();

            return err;
        };

        client.connection_finish();

        if (body_null_or_blank(body)) {
            result.* = json.default_of(Result);

            return;
        }

        try client.body_decode(Result, body, result);

        assert(client.phase == .idle);
    }

    pub fn body_decode(client: *Client, comptime T: type, body: []const u8, result: *T) Error!void {
        assert(body.len <= body_response_bytes_max);
        assert(client.phase == .idle or client.phase == .streaming);

        var diagnostic: json.Diagnostic = undefined;

        const options: json.DecodeOptions = .{
            .diagnostic = &diagnostic,
            .unknown_members = .ignored,
        };

        json.decode(T, &client.region, body, result, options) catch |err| {
            assert(diagnostic.position.line > 0);

            client.diagnostic.position = diagnostic.position;

            return switch (err) {
                error.RegionFull => error.ResponseTooLarge,
                error.DepthExceeded,
                error.Malformed,
                error.MemberMissing,
                error.MemberUnknown,
                error.Mismatch,
                => error.ResponseInvalid,
            };
        };
    }

    pub fn response_empty(client: *Client) Error!void {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        try client.response_head();

        const body = client.body_read() catch |err| {
            client.connection_finish();

            return err;
        };

        assert(body.len <= body_response_bytes_max);

        client.connection_finish();
    }

    pub fn response_ping(client: *Client, result: *Ping) Error!void {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        try client.response_empty();

        result.* = .{
            .api_version = client.head.api_version,
            .builder_version = client.head.builder_version,
            .experimental = client.head.experimental,
            .os_type = client.head.os_type,
            .swarm = client.head.swarm,
        };

        assert(client.phase == .idle);
    }

    pub fn response_path_stat(client: *Client, result: *PathStat) Error!void {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        try client.response_empty();

        const encoded = client.head.path_stat.slice();
        const decoder = std.base64.standard.Decoder;
        const size = decoder.calcSizeForSlice(encoded) catch return error.ResponseInvalid;
        if (size > client.scratch.len) return error.ResponseTooLarge;

        decoder.decode(client.scratch[0..size], encoded) catch return error.ResponseInvalid;

        const text = client.scratch[0..size];

        try client.body_decode(PathStat, text, result);

        assert(client.phase == .idle);
    }

    pub fn response_bytes(client: *Client) Error!ByteStream {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        try client.response_head();

        const reader = if (client.body_absent()) std.Io.Reader.ending else client.body_reader();

        client.phase = .streaming;

        return .{ .client = client, .reader = reader };
    }

    pub fn response_frames(client: *Client) Error!FrameStream {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        const bytes = try client.response_bytes();
        const multiplexed = client.head.content_kind != .raw;

        return .{ .client = client, .frames = .init(bytes.reader, multiplexed) };
    }

    pub fn response_messages(
        client: *Client,
        comptime Message: type,
    ) Error!MessageStreamType(Message) {
        assert(client.phase == .sent);
        assert(client.connection != .closed);

        const bytes = try client.response_bytes();
        return .{ .client = client, .reader = bytes.reader };
    }

    pub fn response_hijack(client: *Client) Error!Hijack {
        assert(client.phase == .sent);
        assert(client.upgrade != null);

        try client.response_head();

        if (client.head.status != 101) {
            if (client.head.status != 200) {
                client.connection_finish();

                return error.UpgradeRefused;
            }
        }

        const multiplexed = client.head.content_kind != .raw;

        client.phase = .hijacked;

        return .{ .client = client, .frames = .init(client.connection.reader(), multiplexed) };
    }

    pub fn response_websocket(client: *Client) Error!WebSocket {
        assert(client.phase == .sent);
        assert(client.websocket_requested);

        try client.response_head();

        if (client.head.status != 101) {
            client.connection_finish();

            return error.UpgradeRefused;
        }

        if (!websocket_accept_valid(&client.websocket_key, client.head.websocket_accept.slice())) {
            client.connection_finish();

            return error.UpgradeRefused;
        }

        client.phase = .hijacked;

        return .{ .client = client };
    }
};

fn websocket_accept_valid(key: *const [24]u8, accept: []const u8) bool {
    assert(key.len == 24);
    assert(accept.len <= http.short_value_bytes_max);

    const guid = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

    var hash = std.crypto.hash.Sha1.init(sha1_options);

    hash.update(key);
    hash.update(guid);

    const digest = hash.finalResult();

    var expected: [28]u8 = undefined;
    const encoded = std.base64.standard.Encoder.encode(&expected, &digest);

    assert(encoded.len == expected.len);

    return std.mem.eql(u8, encoded, accept);
}

fn body_null_or_blank(body: []const u8) bool {
    assert(body.len <= body_response_bytes_max);

    const content = std.mem.trim(u8, body, " \t\r\n");

    assert(content.len <= body.len);

    if (content.len == 0) return true;
    return std.mem.eql(u8, content, "null");
}

fn status_error(status: u16) Error {
    assert(status >= 400);
    assert(status < 600);

    return switch (status) {
        400 => error.BadRequest,
        401 => error.Unauthorized,
        403 => error.Forbidden,
        404 => error.NotFound,
        406 => error.NotAcceptable,
        409 => error.Conflict,
        500 => error.ServerError,
        501 => error.NotImplemented,
        503 => error.Unavailable,
        else => error.StatusUnexpected,
    };
}

const testing = std.testing;

test Client {
    const client = try testing.allocator.create(Client);
    defer testing.allocator.destroy(client);

    const settings: host_module.Settings = .{
        .docker_host = "tcp://127.0.0.1:2375",
        .home = "/nonexistent",
    };

    try client.init(testing.io, &settings);

    try testing.expectEqual(Phase.idle, client.phase);
    try testing.expectEqual(@as(u16, 2375), client.host.tcp.port);
    try testing.expectEqual(@as(u16, 0), client.diagnostic.status);
}

test "the accept key is the SHA-1 of the nonce and the protocol GUID" {
    const key = "dGhlIHNhbXBsZSBub25jZQ==".*;

    try testing.expect(websocket_accept_valid(&key, "s3pPLMBiTxaQ9kYGzzhZRbK+xOo="));
    try testing.expect(!websocket_accept_valid(&key, "s3pPLMBiTxaQ9kYGzzhZRbK+xOp="));
}

test "every failure status maps to a named error" {
    try testing.expectEqual(error.NotFound, status_error(404));
    try testing.expectEqual(error.Conflict, status_error(409));
    try testing.expectEqual(error.StatusUnexpected, status_error(418));
    try testing.expectEqual(error.Unavailable, status_error(503));
}

const TestClient = struct {
    client: *Client,
    text: []u8,

    fn init() !TestClient {
        const client = try testing.allocator.create(Client);
        errdefer testing.allocator.destroy(client);

        const text = try testing.allocator.alloc(u8, body_request_bytes_max);
        errdefer testing.allocator.free(text);

        @memset(text, 'a');

        try client.init(testing.io, &.{
            .docker_config = null,
            .docker_context = null,
            .docker_host = "unix:///nonexistent/docker-zig/docker.sock",
            .docker_tls_verify = null,
            .home = "/nonexistent/docker-zig",
        });

        assert(client.phase == .idle);

        return .{ .client = client, .text = text };
    }

    fn deinit(test_client: *TestClient) void {
        assert(test_client.client.phase == .idle);
        assert(test_client.text.len == body_request_bytes_max);

        testing.allocator.free(test_client.text);
        testing.allocator.destroy(test_client.client);
    }

    fn request_open_full(test_client: *TestClient, room: u32) Error!void {
        assert(room < 1024);
        assert(test_client.client.phase == .idle);

        const prefix = "POST /v1.55/";
        const value = test_client.text[0 .. http.head_bytes_max - prefix.len - room];

        try test_client.client.request_open(.post, "/{id}", &.{value});
    }

    fn head_complete(test_client: *TestClient) Error![]const u8 {
        assert(test_client.client.phase == .request);
        assert(test_client.client.connection == .closed);

        try test_client.client.request_head_complete();

        test_client.client.request_abandon();

        return test_client.client.head_writer.buffered();
    }
};

const VersionCase = struct {
    daemon: []const u8,
    expected: Version,
};

const VersionRefusal = struct {
    daemon: []const u8,
    expected: Error,
};

fn test_ping_set(ping: *Ping, api_version: []const u8) !void {
    assert(api_version.len <= http.short_value_bytes_max);

    ping.* = .{
        .api_version = .empty,
        .builder_version = .empty,
        .experimental = false,
        .os_type = .empty,
        .swarm = .empty,
    };

    try ping.api_version.set(api_version);

    assert(ping.api_version.count == api_version.len);
}

const TestHeader = struct {
    head: []const u8,
    name: []const u8,
};

fn test_header_value(header: *const TestHeader) ?[]const u8 {
    assert(header.head.len > 0);
    assert(header.name.len > 0);

    var lines = std.mem.splitSequence(u8, header.head, "\r\n");

    for (0..header.head.len) |_| {
        const line = lines.next() orelse return null;
        if (!std.mem.startsWith(u8, line, header.name)) continue;
        if (!std.mem.startsWith(u8, line[header.name.len..], ": ")) continue;
        return line[header.name.len + 2 ..];
    }

    return null;
}

test "the negotiated version is the daemon's when older and the client's when newer" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    var ping: Ping = undefined;

    const cases = [_]VersionCase{
        .{ .daemon = "1.44", .expected = api_version_min },
        .{ .daemon = "1.50", .expected = .{ .major = 1, .minor = 50 } },
        .{ .daemon = "1.55", .expected = api_version_default },
        .{ .daemon = "1.56", .expected = api_version_default },
        .{ .daemon = "2.0", .expected = api_version_default },
    };

    for (&cases) |*case| {
        client.api_version = api_version_default;

        try test_ping_set(&ping, case.daemon);
        try client.version_negotiate(&ping);
        try testing.expectEqual(case.expected, client.api_version);
    }

    const refusals = [_]VersionRefusal{
        .{ .daemon = "1.43", .expected = error.VersionUnsupported },
        .{ .daemon = "0.99", .expected = error.VersionUnsupported },
        .{ .daemon = "100.0", .expected = error.ResponseInvalid },
        .{ .daemon = "1.x", .expected = error.ResponseInvalid },
    };

    for (&refusals) |*refusal| {
        client.api_version = .{ .major = 1, .minor = 50 };

        try test_ping_set(&ping, refusal.daemon);
        try testing.expectError(refusal.expected, client.version_negotiate(&ping));
        try testing.expectEqual(Version{ .major = 1, .minor = 50 }, client.api_version);
    }

    try test_ping_set(&ping, "");
    try client.version_negotiate(&ping);
    try testing.expectEqual(Version{ .major = 1, .minor = 50 }, client.api_version);
}

test "a request head names the daemon and closes the connection" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const query: TestQuery = .{ .value = "a b&c" };
    const tail = "\r\nUser-Agent: " ++ user_agent ++ "\r\nConnection: close\r\n\r\n";

    try client.request_open(.get, "/containers/{id}/json", &.{"web 1"});
    try client.request_query(TestQuery, &query);

    try testing.expectEqualStrings(
        "GET /v1.55/containers/web%201/json?value=a%20b%26c HTTP/1.1\r\n" ++
            "Host: " ++ host_header_local ++ tail,
        try test_client.head_complete(),
    );

    try host_module.parse("tcp://10.0.0.2", &client.host);
    try client.request_open_unversioned(.head, "/_ping");

    try testing.expectEqualStrings(
        "HEAD /_ping HTTP/1.1\r\nHost: 10.0.0.2:2375" ++ tail,
        try test_client.head_complete(),
    );

    client.api_version = api_version_min;

    try host_module.parse("tcp://[::1]:2380", &client.host);
    try client.request_open(.delete, "/images/{name}", &.{"localhost:5000/app"});

    try testing.expectEqualStrings(
        "DELETE /v1.44/images/localhost:5000/app HTTP/1.1\r\nHost: [::1]:2380" ++ tail,
        try test_client.head_complete(),
    );
}

test "an upgrade or a websocket head keeps the connection open" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const lead = " HTTP/1.1\r\nHost: " ++ host_header_local ++ "\r\nUser-Agent: " ++ user_agent;

    try client.request_open(.post, "/containers/{id}/attach", &.{"abc"});
    try client.request_upgrade(.tcp);

    try testing.expectEqualStrings(
        "POST /v1.55/containers/abc/attach" ++ lead ++
            "\r\nConnection: Upgrade\r\nUpgrade: tcp\r\n\r\n",
        try test_client.head_complete(),
    );

    try client.request_open(.get, "/containers/{id}/attach/ws", &.{"abc"});
    try client.request_websocket();

    const head = try test_client.head_complete();
    const key = test_header_value(&.{ .head = head, .name = "Sec-WebSocket-Key" });
    const upgrade = test_header_value(&.{ .head = head, .name = "Upgrade" });
    const version_header = test_header_value(&.{ .head = head, .name = "Sec-WebSocket-Version" });
    const connection = test_header_value(&.{ .head = head, .name = "Connection" });
    var nonce: [16]u8 = undefined;

    try std.base64.standard.Decoder.decode(&nonce, key orelse return error.TestMissing);
    try testing.expectEqual(@as(usize, 24), key.?.len);
    try testing.expectEqualStrings("websocket", upgrade orelse return error.TestMissing);
    try testing.expectEqualStrings("13", version_header orelse return error.TestMissing);
    try testing.expectEqualStrings("Upgrade", connection orelse return error.TestMissing);
    try testing.expect(std.mem.endsWith(u8, head, "\r\n\r\n"));
}

test "credentials travel as base64url JSON and empty credentials are left out" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const authentication: model.AuthConfig = .{ .password = "??>>p", .username = "user" };

    try client.request_open(.post, "/images/create", &.{});
    try client.request_authentication(&.{});

    const head_empty = try test_client.head_complete();
    const absent = test_header_value(&.{ .head = head_empty, .name = "X-Registry-Auth" });

    try testing.expectEqual(null, absent);
    try client.request_open(.post, "/images/create", &.{});
    try client.request_authentication(&authentication);

    const head = try test_client.head_complete();
    const header = test_header_value(&.{ .head = head, .name = "X-Registry-Auth" });
    const encoded = header orelse return error.TestMissing;
    var decoded_buffer: [256]u8 = undefined;
    const decoded_length = try std.base64.url_safe.Decoder.calcSizeForSlice(encoded);
    var decoded: model.AuthConfig = undefined;

    try std.base64.url_safe.Decoder.decode(decoded_buffer[0..decoded_length], encoded);
    const decoded_text = decoded_buffer[0..decoded_length];

    try json.decode(model.AuthConfig, &client.region, decoded_text, &decoded, decode_options);
    try testing.expectEqualStrings("??>>p", decoded.password.?);
    try testing.expectEqualStrings("user", decoded.username.?);
    try testing.expectEqual(null, decoded.email);
}

test "registry configurations travel as one base64url JSON object keyed by registry" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;

    const configurations = [_]json.EntryType(model.AuthConfig){
        .{ .key = "registry.local:5000", .value = .{ .username = "??>>u" } },
        .{ .key = "mirror.local", .value = .{ .identity_token = "token" } },
    };

    try client.request_open(.post, "/build", &.{});
    try client.request_registry_configuration(&.{});

    const head_empty = try test_client.head_complete();
    const absent = test_header_value(&.{ .head = head_empty, .name = "X-Registry-Config" });

    try testing.expectEqual(null, absent);
    try client.request_open(.post, "/build", &.{});
    try client.request_registry_configuration(&configurations);

    const head = try test_client.head_complete();
    const header = test_header_value(&.{ .head = head, .name = "X-Registry-Config" });
    const encoded = header orelse return error.TestMissing;
    var decoded_buffer: [256]u8 = undefined;
    const decoded_length = try std.base64.url_safe.Decoder.calcSizeForSlice(encoded);
    var decoded: []const json.EntryType(model.AuthConfig) = undefined;

    try std.base64.url_safe.Decoder.decode(decoded_buffer[0..decoded_length], encoded);

    const text = decoded_buffer[0..decoded_length];

    try json.decode(
        []const json.EntryType(model.AuthConfig),
        &client.region,
        text,
        &decoded,
        decode_options,
    );

    try testing.expectEqual(@as(usize, 2), decoded.len);
    try testing.expectEqualStrings("registry.local:5000", decoded[0].key);
    try testing.expectEqualStrings("??>>u", decoded[0].value.username.?);
    try testing.expectEqualStrings("mirror.local", decoded[1].key);
    try testing.expectEqualStrings("token", decoded[1].value.identity_token.?);
}

const TestQuery = struct {
    value: ?[]const u8 = null,

    pub const query = .{ .value = .{ .format = .plain, .name = "value" } };
};

const TestBody = struct {
    value: ?[]const u8 = null,

    pub const json = .{ .value = "Value" };
};

const TestMeasure = struct {
    value: f64 = 0,

    pub const json = .{ .value = "Value" };
};

const test_header_room_bytes: u32 = test_line_tail.len + 8;

const test_line_tail = " HTTP/1.1\r\nHost: " ++ host_header_local ++
    "\r\nUser-Agent: " ++ user_agent ++ "\r\n";

test "an oversized path or query leaves the client idle and usable" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const text = test_client.text[0..http.head_bytes_max];

    try testing.expectError(error.RequestTooLarge, client.request_open(.get, "/{id}", &.{text}));
    try testing.expectEqual(Phase.idle, client.phase);

    const query: TestQuery = .{ .value = text };

    try client.request_open(.get, "/containers/json", &.{});
    try testing.expectError(error.RequestTooLarge, client.request_query(TestQuery, &query));
    try testing.expectEqual(Phase.idle, client.phase);
}

test "oversized credentials leave the client idle and usable" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const text = test_client.text[0..http.head_bytes_max];
    const authentication: model.AuthConfig = .{ .password = text };

    try client.request_open(.post, "/auth", &.{});
    try testing.expectError(error.RequestTooLarge, client.request_authentication(&authentication));
    try testing.expectEqual(Phase.idle, client.phase);

    const configurations = [_]json.EntryType(model.AuthConfig){
        .{ .key = "registry.local", .value = authentication },
    };

    try client.request_open(.post, "/build", &.{});

    const result = client.request_registry_configuration(&configurations);

    try testing.expectError(error.RequestTooLarge, result);
    try testing.expectEqual(Phase.idle, client.phase);
}

test "a head without room for its headers leaves the client idle and usable" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;

    try test_client.request_open_full(test_header_room_bytes);
    try testing.expectError(error.RequestTooLarge, client.request_upgrade(.tcp));
    try testing.expectEqual(Phase.idle, client.phase);
    try test_client.request_open_full(test_header_room_bytes);
    try testing.expectError(error.RequestTooLarge, client.request_websocket());
    try testing.expectEqual(Phase.idle, client.phase);
    try test_client.request_open_full(0);
    try testing.expectError(error.RequestTooLarge, client.request_send_empty());
    try testing.expectEqual(Phase.idle, client.phase);

    const upload: Upload = .{ .content_length = 1, .reader = std.Io.Reader.ending };

    try test_client.request_open_full(test_header_room_bytes);
    try testing.expectError(error.RequestTooLarge, client.request_send_upload(&upload));
    try testing.expectEqual(Phase.idle, client.phase);
}

test "an oversized body leaves the client idle and usable" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const body: TestBody = .{ .value = test_client.text };

    try client.request_open(.post, "/build", &.{});
    try testing.expectError(error.RequestTooLarge, client.request_send_json(TestBody, &body));
    try testing.expectEqual(Phase.idle, client.phase);
}

test "a body JSON cannot carry leaves the client idle and usable" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;
    const body: TestMeasure = .{ .value = std.math.nan(f64) };

    try client.request_open(.post, "/build", &.{});
    try testing.expectError(error.RequestInvalid, client.request_send_json(TestMeasure, &body));
    try testing.expectEqual(Phase.idle, client.phase);
}

test "a request that cannot connect leaves the client idle" {
    var test_client: TestClient = try .init();
    defer test_client.deinit();

    const client = test_client.client;

    try client.request_open(.get, "/_ping", &.{});
    try testing.expectError(error.ConnectFailed, client.request_send_empty());
    try testing.expectEqual(Phase.idle, client.phase);

    const body: TestBody = .{ .value = "body" };

    try client.request_open(.post, "/containers/create", &.{});
    try testing.expectError(error.ConnectFailed, client.request_send_json(TestBody, &body));
    try testing.expectEqual(Phase.idle, client.phase);
}
