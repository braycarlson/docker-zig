const std = @import("std");

const bounded = @import("bounded");
const http = @import("http.zig");
const json = @import("json");
const platform = @import("platform.zig");

const assert = std.debug.assert;
const path = std.Io.Dir.path;

const Region = json.Region;

pub const address_bytes_max: u32 = 256;
pub const context_default = "default";
pub const file_bytes_max: u32 = 1024 * 1024;
pub const path_bytes_max: u32 = 1024;
pub const port_plain_default: u16 = 2375;
const decode_options: json.DecodeOptions = .{ .diagnostic = null, .unknown_members = .ignored };
const sha256_options: std.crypto.hash.sha2.Sha256.Options = .{};

comptime {
    assert(path_bytes_max >= 260);
    assert(address_bytes_max >= 64);
}

pub const Error = error{
    ConfigurationInvalid,
    ContextInvalid,
    ContextMissing,
    HostInvalid,
    PathTooLong,
    TransportUnsupported,
};

pub const Path = bounded.ArrayType(u8, path_bytes_max);
pub const Name = bounded.ArrayType(u8, address_bytes_max);

pub const Address = struct {
    name: Name,
    port: u16,
};

pub const Host = union(enum) {
    pipe: Path,
    tcp: Address,
    unix: Path,
};

pub const Settings = struct {
    docker_config: ?[]const u8 = null,
    docker_context: ?[]const u8 = null,
    docker_host: ?[]const u8 = null,
    docker_tls_verify: ?[]const u8 = null,
    home: []const u8,
};

pub const Scratch = struct {
    buffer: []u8,
    region: *Region,
};

const ConfigFile = struct {
    context_current: ?[]const u8 = null,

    pub const json = .{ .context_current = "currentContext" };
};

const ContextEndpoint = struct {
    host: ?[]const u8 = null,

    pub const json = .{ .host = "Host" };
};

const ContextEndpoints = struct {
    docker: ?ContextEndpoint = null,

    pub const json = .{ .docker = "docker" };
};

const ContextMeta = struct {
    endpoints: ?ContextEndpoints = null,

    pub const json = .{ .endpoints = "Endpoints" };
};

const Scheme = enum {
    fd,
    http,
    https,
    npipe,
    ssh,
    tcp,
    unix,
};

pub fn parse(text: []const u8, host: *Host) Error!void {
    assert(text.len > 0);

    if (text.len > path_bytes_max * 2) return error.HostInvalid;

    const separator = std.mem.find(u8, text, "://") orelse return error.HostInvalid;

    const scheme = std.meta.stringToEnum(Scheme, text[0..separator]) orelse {
        return error.HostInvalid;
    };

    const rest = text[separator + 3 ..];

    switch (scheme) {
        .fd, .https, .ssh => return error.TransportUnsupported,
        .http, .tcp => try address_parse(rest, host),
        .npipe => try pipe_parse(rest, host),
        .unix => {
            if (rest.len == 0) return error.HostInvalid;
            if (rest[0] != '/') return error.HostInvalid;

            host.* = .{ .unix = .empty };

            host.unix.set(rest) catch return error.PathTooLong;
        },
    }
}

fn pipe_parse(rest: []const u8, host: *Host) Error!void {
    assert(rest.len <= path_bytes_max * 2);

    const prefix = "//./pipe/";
    if (!std.mem.startsWith(u8, rest, prefix)) return error.HostInvalid;
    if (rest.len == prefix.len) return error.HostInvalid;

    host.* = .{ .pipe = .empty };

    host.pipe.set(rest) catch return error.PathTooLong;
    std.mem.replaceScalar(u8, host.pipe.slice_mutable(), '/', '\\');

    assert(std.mem.startsWith(u8, host.pipe.slice(), "\\\\.\\pipe\\"));
}

fn address_parse(rest: []const u8, host: *Host) Error!void {
    assert(rest.len <= path_bytes_max * 2);

    const authority = std.mem.trimEnd(u8, rest, "/");
    if (authority.len == 0) return error.HostInvalid;
    if (std.mem.findScalar(u8, authority, '/') != null) return error.HostInvalid;

    var name = authority;
    var port: u16 = port_plain_default;

    if (authority[0] == '[') {
        const close = std.mem.findScalar(u8, authority, ']') orelse return error.HostInvalid;

        name = authority[1..close];

        if (close + 1 < authority.len) port = try port_parse(authority[close + 1 ..]);
    } else {
        if (std.mem.findScalarLast(u8, authority, ':')) |colon| {
            name = authority[0..colon];
            port = try port_parse(authority[colon..]);
        }

        if (std.mem.findScalar(u8, name, ':') != null) return error.HostInvalid;
    }

    if (name.len == 0) return error.HostInvalid;

    host.* = .{ .tcp = .{ .name = .empty, .port = port } };

    host.tcp.name.set(name) catch return error.HostInvalid;

    assert(host.tcp.port > 0);
}

fn port_parse(text: []const u8) Error!u16 {
    assert(text.len > 0);
    assert(text.len <= path_bytes_max * 2);

    if (text[0] != ':') return error.HostInvalid;

    const port = http.decimal_parse(u16, text[1..]) orelse return error.HostInvalid;
    if (port == 0) return error.HostInvalid;
    return port;
}

pub fn resolve(
    io: std.Io,
    settings: *const Settings,
    host: *Host,
    scratch: *const Scratch,
) Error!void {
    assert(settings.home.len > 0);
    assert(scratch.buffer.len > file_bytes_max);

    if (text_present(settings.docker_host)) |docker_host| {
        try parse(docker_host, host);
        try tls_refuse(host, text_present(settings.docker_tls_verify) != null);

        return;
    }

    var directory: Path = .empty;

    try configuration_directory(settings, &directory);

    var context: Name = .empty;

    if (text_present(settings.docker_context)) |name| {
        context.set(name) catch return error.ContextInvalid;
    } else {
        try context_current(io, directory.slice(), &context, scratch);
    }

    if (std.mem.eql(u8, context.slice(), context_default)) {
        return parse(platform.host_default, host);
    }

    const location = ContextLocation{ .context = context.slice(), .directory = directory.slice() };

    try context_host(io, &location, host, scratch);
}

fn text_present(text: ?[]const u8) ?[]const u8 {
    if (text) |present| assert(present.len <= std.math.maxInt(u32));

    const value = text orelse return null;
    if (value.len == 0) return null;

    assert(value.len > 0);

    return value;
}

fn tls_refuse(host: *const Host, tls: bool) Error!void {
    if (host.* != .tcp) return;

    assert(host.tcp.port > 0);

    if (tls) return error.TransportUnsupported;
}

fn configuration_directory(settings: *const Settings, directory: *Path) Error!void {
    assert(settings.home.len > 0);
    assert(directory.count == 0);

    if (text_present(settings.docker_config)) |configured| {
        directory.set(configured) catch return error.PathTooLong;

        return;
    }

    directory.set(settings.home) catch return error.PathTooLong;
    directory.push_slice(&.{path.sep}) catch return error.PathTooLong;
    directory.push_slice(".docker") catch return error.PathTooLong;

    assert(directory.count > settings.home.len);
}

fn context_current(
    io: std.Io,
    directory: []const u8,
    context: *Name,
    scratch: *const Scratch,
) Error!void {
    assert(directory.len > 0);
    assert(context.count == 0);

    var file_path: Path = .empty;

    try path_join(&file_path, &.{ directory, "config.json" });

    const content = file_read(io, file_path.slice(), scratch.buffer) catch |err| switch (err) {
        error.FileMissing => return context.set(context_default) catch error.ContextInvalid,
        else => |other| return other,
    };

    var configuration: ConfigFile = undefined;

    scratch.region.reset();

    json.decode(ConfigFile, scratch.region, content, &configuration, decode_options) catch {
        return error.ConfigurationInvalid;
    };

    const name = text_present(configuration.context_current) orelse context_default;

    context.set(name) catch return error.ContextInvalid;

    assert(context.count > 0);
}

const ContextLocation = struct {
    context: []const u8,
    directory: []const u8,
};

fn context_host(
    io: std.Io,
    location: *const ContextLocation,
    host: *Host,
    scratch: *const Scratch,
) Error!void {
    assert(location.context.len > 0);
    assert(location.directory.len > 0);

    var digest: [std.crypto.hash.sha2.Sha256.digest_length]u8 = undefined;

    std.crypto.hash.sha2.Sha256.hash(location.context, &digest, sha256_options);

    const hex = std.fmt.bytesToHex(digest, .lower);
    var file_path: Path = .empty;

    try path_join(&file_path, &.{ location.directory, "contexts", "meta", &hex, "meta.json" });

    const content = file_read(io, file_path.slice(), scratch.buffer) catch |err| switch (err) {
        error.FileMissing => return error.ContextMissing,
        else => |other| return other,
    };

    var meta: ContextMeta = undefined;

    scratch.region.reset();

    json.decode(ContextMeta, scratch.region, content, &meta, decode_options) catch {
        return error.ContextInvalid;
    };

    const endpoints = meta.endpoints orelse return error.ContextInvalid;
    const endpoint = endpoints.docker orelse return error.ContextInvalid;
    const text = text_present(endpoint.host) orelse return error.ContextInvalid;

    try parse(text, host);

    var tls_path: Path = .empty;

    try path_join(&tls_path, &.{ location.directory, "contexts", "tls", &hex, "docker" });

    try tls_refuse(host, try directory_exists(io, tls_path.slice()));
}

fn directory_exists(io: std.Io, directory: []const u8) Error!bool {
    assert(directory.len > 0);
    assert(directory.len <= path_bytes_max);

    std.Io.Dir.cwd().access(io, directory, .{
        .execute = false,
        .follow_symlinks = true,
        .read = false,
        .write = false,
    }) catch |err| switch (err) {
        error.FileNotFound => return false,
        else => return error.ConfigurationInvalid,
    };

    return true;
}

fn path_join(target: *Path, parts: []const []const u8) Error!void {
    assert(target.count == 0);
    assert(parts.len > 0);

    for (parts, 0..) |part, index| {
        if (index > 0) target.push_slice(&.{path.sep}) catch return error.PathTooLong;

        target.push_slice(part) catch return error.PathTooLong;
    }

    assert(target.count > 0);
}

const ReadError = error{FileMissing} || Error;

fn file_read(io: std.Io, file_path: []const u8, buffer: []u8) ReadError![]const u8 {
    assert(file_path.len > 0);
    assert(buffer.len > file_bytes_max);

    const root = std.Io.Dir.cwd();

    const content = root.readFile(io, file_path, buffer[0 .. file_bytes_max + 1]) catch |err| {
        return switch (err) {
            error.FileNotFound => error.FileMissing,
            else => error.ConfigurationInvalid,
        };
    };

    if (content.len > file_bytes_max) return error.ConfigurationInvalid;
    return content;
}

const testing = std.testing;

const ParseCase = struct {
    expected: Host,
    text: []const u8,
};

fn unix_of(text: []const u8) !Host {
    assert(text.len > 0);
    assert(text[0] == '/');

    var result: Host = .{ .unix = .empty };

    try result.unix.set(text);

    return result;
}

fn pipe_of(text: []const u8) !Host {
    assert(text.len > 0);
    assert(std.mem.startsWith(u8, text, "\\\\.\\pipe\\"));

    var result: Host = .{ .pipe = .empty };

    try result.pipe.set(text);

    return result;
}

const TestAddress = struct {
    name: []const u8,
    port: u16,
};

fn tcp_of(address: *const TestAddress) !Host {
    assert(address.name.len > 0);
    assert(address.port > 0);

    var result: Host = .{ .tcp = .{ .name = .empty, .port = address.port } };

    try result.tcp.name.set(address.name);

    return result;
}

test "every DOCKER_HOST form the SDK can reach parses to its transport" {
    const cases = [_]ParseCase{
        .{ .expected = try unix_of("/var/run/docker.sock"), .text = "unix:///var/run/docker.sock" },
        .{
            .expected = try pipe_of("\\\\.\\pipe\\docker_engine"),
            .text = "npipe:////./pipe/docker_engine",
        },
        .{
            .expected = try tcp_of(&.{ .name = "10.0.0.2", .port = 2375 }),
            .text = "tcp://10.0.0.2",
        },
        .{
            .expected = try tcp_of(&.{ .name = "docker.local", .port = 2377 }),
            .text = "tcp://docker.local:2377/",
        },
        .{ .expected = try tcp_of(&.{ .name = "::1", .port = 2380 }), .text = "tcp://[::1]:2380" },
        .{
            .expected = try tcp_of(&.{ .name = "localhost", .port = 80 }),
            .text = "http://localhost:80",
        },
    };

    for (cases) |case| {
        var host: Host = undefined;

        try parse(case.text, &host);
        try testing.expectEqualDeep(case.expected, host);
    }
}

test "hosts the SDK cannot reach are refused by name" {
    const unsupported = [_][]const u8{ "ssh://user@remote", "https://remote:2376", "fd://" };

    const invalid = [_][]const u8{
        "unix://relative.sock",
        "tcp://",
        "tcp://host:0",
        "tcp://host:70000",
        "tcp://host:2375/base",
        "npipe:////./other/name",
        "docker.sock",
        "gopher://host",
    };

    for (unsupported) |text| {
        var host: Host = undefined;

        try testing.expectError(error.TransportUnsupported, parse(text, &host));
    }

    for (invalid) |text| {
        var host: Host = undefined;

        try testing.expectError(error.HostInvalid, parse(text, &host));
    }
}

const TestScratch = struct {
    buffer: [file_bytes_max + 1]u8,
    region: Region,
    region_buffer: [64 * 1024]u8,

    fn slices(test_scratch: *TestScratch) Scratch {
        assert(test_scratch.buffer.len == file_bytes_max + 1);

        test_scratch.region = .init(&test_scratch.region_buffer);

        return .{ .buffer = &test_scratch.buffer, .region = &test_scratch.region };
    }
};

test "the current context in config.json selects the endpoint in its meta.json" {
    var temporary = testing.tmpDir(.{
        .access_sub_paths = true,
        .follow_symlinks = true,
        .iterate = false,
    });

    defer temporary.cleanup();

    const io = testing.io;
    const hex = comptime std.fmt.bytesToHex(digest_of("desktop-linux"), .lower);
    const meta_directory = ".docker/contexts/meta/" ++ hex;

    try temporary.dir.createDirPath(io, meta_directory);

    try temporary.dir.writeFile(io, .{
        .sub_path = ".docker/config.json",
        .data = "{\"auths\": {}, \"currentContext\": \"desktop-linux\"}",
        .flags = .{ .exclusive = false, .read = false, .truncate = true },
    });

    try temporary.dir.writeFile(io, .{
        .sub_path = meta_directory ++ "/meta.json",
        .data = "{\"Name\":\"desktop-linux\",\"Endpoints\":{\"docker\":" ++
            "{\"Host\":\"unix:///home/user/.docker/desktop/docker.sock\"," ++
            "\"SkipTLSVerify\":false}}}",
        .flags = .{ .exclusive = false, .read = false, .truncate = true },
    });

    var home: [path_bytes_max]u8 = undefined;
    const home_length = try temporary.dir.realPath(io, &home);
    const test_scratch = try testing.allocator.create(TestScratch);
    defer testing.allocator.destroy(test_scratch);

    const scratch = test_scratch.slices();

    const settings = Settings{
        .docker_config = null,
        .docker_context = null,
        .docker_host = null,
        .docker_tls_verify = null,
        .home = home[0..home_length],
    };

    var host: Host = undefined;

    try resolve(io, &settings, &host, &scratch);
    try testing.expectEqualStrings("/home/user/.docker/desktop/docker.sock", host.unix.slice());

    const explicit = Settings{
        .docker_config = null,
        .docker_context = "missing",
        .docker_host = null,
        .docker_tls_verify = null,
        .home = home[0..home_length],
    };

    try testing.expectError(error.ContextMissing, resolve(io, &explicit, &host, &scratch));

    const overridden = Settings{
        .docker_config = null,
        .docker_context = "missing",
        .docker_host = "tcp://127.0.0.1:2375",
        .docker_tls_verify = "1",
        .home = home[0..home_length],
    };

    try testing.expectError(error.TransportUnsupported, resolve(io, &overridden, &host, &scratch));
}

const SettingsCase = struct {
    expected: Error,
    settings: Settings,
};

const test_home_missing = "/nonexistent/docker-zig";

fn test_meta_of(comptime host: []const u8) []const u8 {
    comptime assert(host.len > 0);
    comptime assert(std.mem.find(u8, host, "://") != null);

    return "{\"Endpoints\": {\"docker\": {\"Host\": \"" ++ host ++ "\"}}}";
}

fn test_host_expect(expected_text: []const u8, actual: *const Host) !void {
    assert(expected_text.len > 0);
    assert(std.mem.find(u8, expected_text, "://") != null);

    var expected: Host = undefined;

    try parse(expected_text, &expected);
    try testing.expectEqual(std.meta.activeTag(expected), std.meta.activeTag(actual.*));

    switch (expected) {
        .pipe => |*pipe| try testing.expectEqualStrings(pipe.slice(), actual.pipe.slice()),
        .tcp => |*address| {
            try testing.expectEqualStrings(address.name.slice(), actual.tcp.name.slice());
            try testing.expectEqual(address.port, actual.tcp.port);
        },
        .unix => |*socket| try testing.expectEqualStrings(socket.slice(), actual.unix.slice()),
    }
}

const TestContext = struct {
    meta: []const u8,
    name: []const u8,
};

const TestFile = struct {
    data: []const u8,
    sub_path: []const u8,
};

const TestDocker = struct {
    home_buffer: [path_bytes_max]u8,
    home_length: u32,
    scratch: TestScratch,
    temporary: testing.TmpDir,

    fn create() !*TestDocker {
        const docker = try testing.allocator.create(TestDocker);
        errdefer testing.allocator.destroy(docker);

        docker.temporary = testing.tmpDir(.{
            .access_sub_paths = true,
            .follow_symlinks = true,
            .iterate = false,
        });

        errdefer docker.temporary.cleanup();

        try docker.temporary.dir.createDirPath(testing.io, ".docker");

        const home_length = try docker.temporary.dir.realPath(testing.io, &docker.home_buffer);

        docker.home_length = @intCast(home_length);

        assert(docker.home_length > 0);
        assert(docker.home_length <= path_bytes_max);

        return docker;
    }

    fn destroy(docker: *TestDocker) void {
        assert(docker.home_length > 0);
        assert(docker.home_length <= path_bytes_max);

        docker.temporary.cleanup();
        testing.allocator.destroy(docker);
    }

    fn home(docker: *const TestDocker) []const u8 {
        assert(docker.home_length > 0);
        assert(docker.home_length <= path_bytes_max);

        return docker.home_buffer[0..docker.home_length];
    }

    fn settings(docker: *const TestDocker) Settings {
        assert(docker.home_length > 0);

        const result = Settings{
            .docker_config = null,
            .docker_context = null,
            .docker_host = null,
            .docker_tls_verify = null,
            .home = docker.home(),
        };

        assert(result.home.len == docker.home_length);

        return result;
    }

    fn config_write(docker: *TestDocker, data: []const u8) !void {
        assert(data.len > 0);
        assert(data.len <= file_bytes_max + 1);

        try docker.file_write(&.{ .data = data, .sub_path = ".docker/config.json" });
    }

    fn file_write(docker: *TestDocker, file: *const TestFile) !void {
        assert(file.sub_path.len > 0);
        assert(file.data.len <= file_bytes_max + 1);

        try docker.temporary.dir.writeFile(testing.io, .{
            .sub_path = file.sub_path,
            .data = file.data,
            .flags = .{ .exclusive = false, .read = false, .truncate = true },
        });
    }

    fn context_write(docker: *TestDocker, context: *const TestContext) !void {
        assert(context.name.len > 0);
        assert(context.meta.len > 0);

        var digest: [std.crypto.hash.sha2.Sha256.digest_length]u8 = undefined;

        std.crypto.hash.sha2.Sha256.hash(context.name, &digest, sha256_options);

        const hex = std.fmt.bytesToHex(digest, .lower);
        var directory_buffer: [128]u8 = undefined;
        const directory_format = ".docker/contexts/meta/{s}";
        const directory = try std.mem.print(&directory_buffer, directory_format, .{&hex});
        var file_buffer: [160]u8 = undefined;
        const file_path = try std.mem.print(&file_buffer, "{s}/meta.json", .{directory});

        try docker.temporary.dir.createDirPath(testing.io, directory);
        try docker.file_write(&.{ .data = context.meta, .sub_path = file_path });
    }

    fn tls_write(docker: *TestDocker, name: []const u8) !void {
        assert(name.len > 0);
        assert(docker.home_length > 0);

        var digest: [std.crypto.hash.sha2.Sha256.digest_length]u8 = undefined;

        std.crypto.hash.sha2.Sha256.hash(name, &digest, sha256_options);

        const hex = std.fmt.bytesToHex(digest, .lower);
        var directory_buffer: [128]u8 = undefined;
        const directory_format = ".docker/contexts/tls/{s}/docker";
        const directory = try std.mem.print(&directory_buffer, directory_format, .{&hex});

        try docker.temporary.dir.createDirPath(testing.io, directory);
    }

    fn settings_resolve(docker: *TestDocker, settings_given: *const Settings, host: *Host) !void {
        assert(settings_given.home.len > 0);
        assert(docker.home_length > 0);

        const scratch = docker.scratch.slices();

        try resolve(testing.io, settings_given, host, &scratch);
    }
};

test "a host at its length limit parses and one byte more is refused" {
    const name: [path_bytes_max]u8 = @splat('a');
    const pipe_prefix = "npipe:////./pipe/";
    var host: Host = undefined;

    try parse("unix:///" ++ name[0 .. path_bytes_max - 1], &host);
    try testing.expectEqual(path_bytes_max, host.unix.count);
    try parse(pipe_prefix ++ name[0 .. path_bytes_max - 9], &host);
    try testing.expectEqual(path_bytes_max, host.pipe.count);
    try parse("tcp://" ++ name[0..address_bytes_max], &host);
    try testing.expectEqual(address_bytes_max, host.tcp.name.count);

    const pipe_long = pipe_prefix ++ name[0 .. path_bytes_max - 8];
    const tcp_long = "tcp://" ++ name[0 .. address_bytes_max + 1];

    try testing.expectError(error.PathTooLong, parse("unix:///" ++ name, &host));
    try testing.expectError(error.PathTooLong, parse(pipe_long, &host));
    try testing.expectError(error.HostInvalid, parse(tcp_long, &host));
}

test "an address is a name or a bracketed IPv6 literal with an optional decimal port" {
    const invalid = [_][]const u8{
        "tcp://::1",
        "tcp://fe80::1:2375",
        "tcp://host:+80",
        "tcp://host:8_0",
        "tcp://host:-1",
        "tcp://host:",
        "tcp://:2375",
        "tcp://[::1",
        "tcp://[]:2375",
        "tcp://[::1]x",
        "tcp://[::1]:",
    };

    for (invalid) |text| {
        var host: Host = undefined;

        testing.expectError(error.HostInvalid, parse(text, &host)) catch |err| {
            std.debug.print("accepted: {s}\n", .{text});

            return err;
        };
    }

    var host: Host = undefined;

    try parse("tcp://[::1]", &host);
    try test_host_expect("tcp://[::1]:2375", &host);
    try parse("tcp://[fe80::1%25eth0]:2376", &host);
    try testing.expectEqualStrings("fe80::1%25eth0", host.tcp.name.slice());
    try parse("tcp://docker.local:65535", &host);
    try testing.expectEqual(@as(u16, 65535), host.tcp.port);
}

test "settings longer than any host, path, or name are refused rather than asserted" {
    const test_scratch = try testing.allocator.create(TestScratch);
    defer testing.allocator.destroy(test_scratch);

    const scratch = test_scratch.slices();
    const long: [path_bytes_max * 4]u8 = @splat('a');
    const host_long = "tcp://" ++ long;

    const cases = [_]SettingsCase{
        .{
            .expected = error.HostInvalid,
            .settings = .{
                .docker_config = null,
                .docker_context = null,
                .docker_host = host_long,
                .docker_tls_verify = null,
                .home = test_home_missing,
            },
        },
        .{
            .expected = error.PathTooLong,
            .settings = .{
                .docker_config = &long,
                .docker_context = null,
                .docker_host = null,
                .docker_tls_verify = null,
                .home = test_home_missing,
            },
        },
        .{
            .expected = error.ContextInvalid,
            .settings = .{
                .docker_config = null,
                .docker_context = &long,
                .docker_host = null,
                .docker_tls_verify = null,
                .home = test_home_missing,
            },
        },
        .{
            .expected = error.TransportUnsupported,
            .settings = .{
                .docker_config = null,
                .docker_context = null,
                .docker_host = "tcp://127.0.0.1",
                .docker_tls_verify = &long,
                .home = test_home_missing,
            },
        },
        .{
            .expected = error.PathTooLong,
            .settings = .{
                .docker_config = null,
                .docker_context = null,
                .docker_host = null,
                .docker_tls_verify = null,
                .home = &long,
            },
        },
    };

    for (&cases) |*case| {
        var host: Host = undefined;
        const resolved = resolve(testing.io, &case.settings, &host, &scratch);

        try testing.expectError(case.expected, resolved);
    }
}

test "a config without a usable current context selects the platform default" {
    const docker = try TestDocker.create();
    defer docker.destroy();

    const configurations = [_][]const u8{
        "{}",
        "{\"currentContext\": \"\"}",
        "{\"currentContext\": null}",
        "{\"auths\": {}, \"currentContext\": \"default\"}",
    };

    for (configurations) |configuration| {
        var host: Host = undefined;

        try docker.config_write(configuration);
        try docker.settings_resolve(&docker.settings(), &host);
        try test_host_expect(platform.host_default, &host);
    }

    var explicit = docker.settings();
    var host: Host = undefined;

    explicit.docker_context = context_default;

    try docker.config_write("{\"currentContext\": \"elsewhere\"}");
    try docker.settings_resolve(&explicit, &host);
    try test_host_expect(platform.host_default, &host);
}

test "a config or a context that cannot be read is refused by name" {
    const docker = try TestDocker.create();
    defer docker.destroy();

    const configurations = [_][]const u8{ "not json", "{\"currentContext\": 5}", "[]" };
    var host: Host = undefined;

    for (configurations) |configuration| {
        try docker.config_write(configuration);

        const resolved = docker.settings_resolve(&docker.settings(), &host);

        try testing.expectError(error.ConfigurationInvalid, resolved);
    }

    const metas = [_][]const u8{
        "not json",
        "{}",
        "{\"Endpoints\": {}}",
        "{\"Endpoints\": {\"docker\": {}}}",
        "{\"Endpoints\": {\"docker\": {\"Host\": \"\"}}}",
    };

    try docker.config_write("{\"currentContext\": \"broken\"}");

    for (metas) |meta| {
        try docker.context_write(&.{ .meta = meta, .name = "broken" });

        const resolved = docker.settings_resolve(&docker.settings(), &host);

        try testing.expectError(error.ContextInvalid, resolved);
    }

    try docker.context_write(&.{ .meta = test_meta_of("ssh://remote"), .name = "broken" });

    const unsupported = docker.settings_resolve(&docker.settings(), &host);

    try testing.expectError(error.TransportUnsupported, unsupported);
    try docker.config_write("{\"currentContext\": \"absent\"}");

    const missing = docker.settings_resolve(&docker.settings(), &host);

    try testing.expectError(error.ContextMissing, missing);
}

test "a config that is a directory is refused rather than read" {
    const docker = try TestDocker.create();
    defer docker.destroy();

    var host: Host = undefined;

    try docker.temporary.dir.createDirPath(testing.io, ".docker/config.json");

    const resolved = docker.settings_resolve(&docker.settings(), &host);

    try testing.expectError(error.ConfigurationInvalid, resolved);
}

test "a config at the size limit is read and one byte more is refused" {
    const docker = try TestDocker.create();
    defer docker.destroy();

    const content = try testing.allocator.alloc(u8, file_bytes_max + 1);
    defer testing.allocator.free(content);

    var host: Host = undefined;

    @memset(content, ' ');
    @memcpy(content[0..2], "{}");

    try docker.config_write(content[0..file_bytes_max]);
    try docker.settings_resolve(&docker.settings(), &host);
    try test_host_expect(platform.host_default, &host);
    try docker.config_write(content);

    const resolved = docker.settings_resolve(&docker.settings(), &host);

    try testing.expectError(error.ConfigurationInvalid, resolved);
}

test "TLS material refuses a TCP context and is ignored by a socket context" {
    const docker = try TestDocker.create();
    defer docker.destroy();

    try docker.context_write(&.{ .meta = test_meta_of("tcp://10.0.0.2"), .name = "remote" });
    try docker.context_write(&.{ .meta = test_meta_of("unix:///run/d.sock"), .name = "local" });
    try docker.tls_write("remote");
    try docker.tls_write("local");

    var host: Host = undefined;
    var settings = docker.settings();

    settings.docker_context = "remote";

    try testing.expectError(error.TransportUnsupported, docker.settings_resolve(&settings, &host));

    settings.docker_context = "local";

    try docker.settings_resolve(&settings, &host);
    try test_host_expect("unix:///run/d.sock", &host);
}

test "DOCKER_CONFIG replaces the directory under the home" {
    const docker = try TestDocker.create();
    defer docker.destroy();

    var directory_buffer: [path_bytes_max]u8 = undefined;
    var host: Host = undefined;
    var settings = docker.settings();

    const directory = try std.mem.print(&directory_buffer, "{s}{c}.docker", .{
        docker.home(),
        path.sep,
    });

    try docker.config_write("{\"currentContext\": \"chosen\"}");
    try docker.context_write(&.{ .meta = test_meta_of("tcp://10.0.0.9"), .name = "chosen" });

    settings.home = test_home_missing;
    settings.docker_config = directory;

    try docker.settings_resolve(&settings, &host);
    try test_host_expect("tcp://10.0.0.9", &host);
}

fn digest_of(comptime text: []const u8) [std.crypto.hash.sha2.Sha256.digest_length]u8 {
    comptime assert(text.len > 0);

    @setEvalBranchQuota(100_000);

    var digest: [std.crypto.hash.sha2.Sha256.digest_length]u8 = undefined;

    std.crypto.hash.sha2.Sha256.hash(text, &digest, sha256_options);

    assert(digest.len == 32);

    return digest;
}
