const std = @import("std");

const bounded = @import("bounded");
const host_module = @import("host.zig");
const platform = @import("platform.zig");

const assert = std.debug.assert;
const testing = std.testing;

const Host = host_module.Host;
const HostName = std.Io.net.HostName;
const IP6Address = std.Io.net.Ip6Address;
const IPAddress = std.Io.net.IpAddress;
const Lookup = std.Io.Future(HostName.LookupError!void);

pub const address_count_max: u32 = 16;
pub const lookup_result_count_max: u32 = 64;
pub const pipe_attempt_count_max: u32 = 20;
pub const pipe_busy_delay_ms: i64 = 50;

const connect_options: IPAddress.ConnectOptions = .{
    .mode = .stream,
    .protocol = .tcp,
    .timeout = .none,
};

comptime {
    assert(address_count_max > 0);
    assert(lookup_result_count_max >= address_count_max);
    assert(pipe_attempt_count_max > 1);
    assert(pipe_busy_delay_ms > 0);
}

pub const Error = error{
    Canceled,
    ConnectFailed,
    WriteFailed,
};

pub const Addresses = bounded.ArrayType(IPAddress, address_count_max);

pub const Buffers = struct {
    read: []u8,
    write: []u8,
};

const Pipe = struct {
    file: std.Io.File,
    reader: std.Io.File.Reader,
    writer: std.Io.File.Writer,
};

const Socket = struct {
    reader: std.Io.net.Stream.Reader,
    stream: std.Io.net.Stream,
    writer: std.Io.net.Stream.Writer,
};

pub const Connection = union(enum) {
    closed,
    pipe: Pipe,
    socket: Socket,

    pub fn open(
        connection: *Connection,
        io: std.Io,
        host: *const Host,
        addresses: []const IPAddress,
        buffers: *const Buffers,
    ) Error!void {
        assert(connection.* == .closed);
        assert(addresses.len <= address_count_max);
        assert(buffers.read.len > 0);
        if (host.* == .tcp) assert(addresses.len > 0);

        switch (host.*) {
            .pipe => |*pipe_path| try connection.pipe_open(io, pipe_path.slice(), buffers),
            .tcp => try connection.tcp_open(io, addresses, buffers),
            .unix => |*socket_path| {
                const address = std.Io.net.UnixAddress.init(socket_path.slice()) catch {
                    return error.ConnectFailed;
                };

                const stream = address.connect(io) catch return error.ConnectFailed;

                connection.socket_adopt(io, &stream, buffers);
            },
        }

        assert(connection.* != .closed);
    }

    fn socket_adopt(
        connection: *Connection,
        io: std.Io,
        stream: *const std.Io.net.Stream,
        buffers: *const Buffers,
    ) void {
        assert(connection.* == .closed);
        assert(buffers.read.len > 0);
        assert(buffers.write.len > 0);

        connection.* = .{ .socket = .{
            .reader = stream.reader(io, buffers.read),
            .stream = stream.*,
            .writer = stream.writer(io, buffers.write),
        } };
    }

    fn pipe_open(
        connection: *Connection,
        io: std.Io,
        pipe_path: []const u8,
        buffers: *const Buffers,
    ) Error!void {
        assert(connection.* == .closed);
        assert(pipe_path.len > 0);
        assert(buffers.read.len > 0);
        assert(buffers.write.len > 0);

        for (0..pipe_attempt_count_max) |_| {
            const file = std.Io.Dir.cwd().openFile(io, pipe_path, .{
                .allow_ctty = false,
                .allow_directory = false,
                .follow_symlinks = true,
                .lock = .none,
                .lock_nonblocking = false,
                .mode = .read_write,
                .path_only = false,
                .resolve_beneath = false,
            }) catch |err| switch (err) {
                error.PipeBusy => {
                    try pipe_delay(io);

                    continue;
                },
                else => return error.ConnectFailed,
            };

            connection.* = .{ .pipe = .{
                .file = file,
                .reader = file.readerStreaming(io, buffers.read),
                .writer = file.writerStreaming(io, buffers.write),
            } };

            return;
        }

        return error.ConnectFailed;
    }

    fn tcp_open(
        connection: *Connection,
        io: std.Io,
        addresses: []const IPAddress,
        buffers: *const Buffers,
    ) Error!void {
        assert(connection.* == .closed);
        assert(addresses.len > 0);
        assert(addresses.len <= address_count_max);
        assert(buffers.read.len > 0);
        assert(buffers.write.len > 0);

        for (addresses) |*address| {
            const stream = address_connect(io, address) catch |err| switch (err) {
                error.Canceled => return error.Canceled,
                error.ConnectFailed => continue,
            };

            connection.socket_adopt(io, &stream, buffers);

            return;
        }

        return error.ConnectFailed;
    }

    pub fn reader(connection: *Connection) *std.Io.Reader {
        assert(connection.* != .closed);

        const result = switch (connection.*) {
            .closed => unreachable,
            .pipe => |*pipe| &pipe.reader.interface,
            .socket => |*socket| &socket.reader.interface,
        };

        assert(result.buffer.len > 0);

        return result;
    }

    pub fn writer(connection: *Connection) *std.Io.Writer {
        assert(connection.* != .closed);

        const result = switch (connection.*) {
            .closed => unreachable,
            .pipe => |*pipe| &pipe.writer.interface,
            .socket => |*socket| &socket.writer.interface,
        };

        assert(result.buffer.len > 0);

        return result;
    }

    pub fn write_close(connection: *Connection, io: std.Io) Error!void {
        assert(connection.* != .closed);

        connection.writer().flush() catch return error.WriteFailed;

        switch (connection.*) {
            .closed => unreachable,
            .pipe => |*pipe| platform.pipe_write_close(&pipe.file) catch return error.WriteFailed,
            .socket => |*socket| socket.stream.shutdown(io, .send) catch return error.WriteFailed,
        }
    }

    pub fn close(connection: *Connection, io: std.Io) void {
        switch (connection.*) {
            .closed => {},
            .pipe => |*pipe| pipe.file.close(io),
            .socket => |*socket| socket.stream.close(io),
        }

        connection.* = .closed;

        assert(connection.* == .closed);
    }
};

fn pipe_delay(io: std.Io) error{Canceled}!void {
    return io.sleep(.fromMilliseconds(pipe_busy_delay_ms), .awake);
}

fn address_connect(
    io: std.Io,
    address: *const IPAddress,
) error{ Canceled, ConnectFailed }!std.Io.net.Stream {
    assert(address.getPort() > 0);

    return address.connect(io, connect_options) catch |err| switch (err) {
        error.Canceled => error.Canceled,
        else => error.ConnectFailed,
    };
}

pub fn addresses_resolve(io: std.Io, host: *const Host, addresses: *Addresses) Error!void {
    assert(addresses.count == 0);

    const address = switch (host.*) {
        .pipe, .unix => return,
        .tcp => |*tcp| tcp,
    };

    assert(address.name.count > 0);
    assert(address.port > 0);

    if (IPAddress.parse(address.name.slice(), address.port)) |literal| {
        addresses.push_slot_assume_capacity().* = literal;
    } else |_| {
        try addresses_lookup(io, address, addresses);
    }

    assert(addresses.count > 0);
    assert(addresses.count <= address_count_max);
}

fn addresses_lookup(
    io: std.Io,
    address: *const host_module.Address,
    addresses: *Addresses,
) Error!void {
    assert(address.port > 0);
    assert(addresses.count == 0);

    const name = HostName.init(address.name.slice()) catch return error.ConnectFailed;

    var canonical_name: [HostName.max_len]u8 = undefined;
    var results_buffer: [lookup_result_count_max]HostName.LookupResult = undefined;
    var results: std.Io.Queue(HostName.LookupResult) = .init(&results_buffer);

    const options: HostName.LookupOptions = .{
        .canonical_name_buffer = &canonical_name,
        .family = null,
        .port = address.port,
    };

    var lookup = io.async(HostName.lookup, .{ name, io, &results, options });
    const collected = addresses_collect(io, &results, addresses);
    const looked_up = lookup_finish(io, &lookup);

    try collected;
    if (addresses.count > 0) return;

    try looked_up;

    return error.ConnectFailed;
}

fn lookup_finish(io: std.Io, lookup: *Lookup) error{ Canceled, ConnectFailed }!void {
    lookup.cancel(io) catch |err| switch (err) {
        error.Canceled => return error.Canceled,
        else => return error.ConnectFailed,
    };
}

fn addresses_collect(
    io: std.Io,
    results: *std.Io.Queue(HostName.LookupResult),
    addresses: *Addresses,
) Error!void {
    assert(addresses.count == 0);

    for (0..lookup_result_count_max) |_| {
        const result = lookup_result_next(io, results) catch |err| switch (err) {
            error.Canceled => return error.Canceled,
            error.Closed => break,
        };

        switch (result) {
            .address => |ip| {
                if (addresses.full()) continue;

                addresses.push_slot_assume_capacity().* = ip;
            },
            .canonical_name => {},
        }
    }

    assert(addresses.count <= address_count_max);
}

fn lookup_result_next(
    io: std.Io,
    results: *std.Io.Queue(HostName.LookupResult),
) error{ Canceled, Closed }!HostName.LookupResult {
    return results.getOne(io);
}

fn address_loopback(address: *const IPAddress) bool {
    const loopback = switch (address.*) {
        .ip4 => |ip4| ip4.bytes[0] == 127,
        .ip6 => |ip6| std.mem.eql(u8, &ip6.bytes, &IP6Address.loopback(0).bytes),
    };

    return loopback;
}

test "a tcp address literal resolves to itself without a lookup" {
    const cases = [_]struct { expected: IPAddress, text: []const u8 }{
        .{
            .expected = .{ .ip4 = .{ .bytes = .{ 10, 0, 0, 2 }, .port = 2375 } },
            .text = "tcp://10.0.0.2",
        },
        .{
            .expected = .{ .ip6 = .loopback(2380) },
            .text = "tcp://[::1]:2380",
        },
    };

    for (cases) |case| {
        var host: Host = undefined;
        var addresses: Addresses = .empty;

        try host_module.parse(case.text, &host);
        try addresses_resolve(testing.io, &host, &addresses);
        try testing.expectEqual(@as(u32, 1), addresses.count);
        try testing.expect(addresses.get(0).eql(&case.expected));
    }
}

test "a socket or pipe host needs no address" {
    var host: Host = undefined;
    var addresses: Addresses = .empty;

    try host_module.parse("unix:///var/run/docker.sock", &host);
    try addresses_resolve(testing.io, &host, &addresses);
    try testing.expectEqual(@as(u32, 0), addresses.count);
}

test "a tcp host name is looked up once into loopback addresses on its port" {
    var host: Host = undefined;
    var addresses: Addresses = .empty;

    try host_module.parse("tcp://localhost:2375", &host);
    try addresses_resolve(testing.io, &host, &addresses);
    try testing.expect(addresses.count > 0);

    for (addresses.slice()) |*address| {
        try testing.expect(address_loopback(address));
        try testing.expectEqual(@as(u16, 2375), address.getPort());
    }
}

test "a tcp host name that does not resolve fails to connect" {
    var host: Host = undefined;
    var addresses: Addresses = .empty;

    try host_module.parse("tcp://docker-zig.invalid:2375", &host);
    try testing.expectError(error.ConnectFailed, addresses_resolve(testing.io, &host, &addresses));
    try testing.expectEqual(@as(u32, 0), addresses.count);
}
