const std = @import("std");

const bounded = @import("bounded");

const assert = std.debug.assert;

pub const head_bytes_max: u32 = 64 * 1024;
pub const header_value_bytes_max: u32 = 4096;
pub const short_value_bytes_max: u32 = 64;

comptime {
    assert(header_value_bytes_max < head_bytes_max);
    assert(short_value_bytes_max < header_value_bytes_max);
}

pub const Error = error{ResponseInvalid};

pub const Header = struct {
    name: []const u8,
    value: []const u8,
};

pub const Text = bounded.ArrayType(u8, header_value_bytes_max);
pub const Short = bounded.ArrayType(u8, short_value_bytes_max);

pub const Version = struct {
    major: u16,
    minor: u16,

    pub fn parse(text: []const u8) Error!Version {
        assert(text.len <= short_value_bytes_max);

        const dot = std.mem.findScalar(u8, text, '.') orelse return error.ResponseInvalid;
        const major = decimal_parse(u16, text[0..dot]) orelse return error.ResponseInvalid;
        const minor = decimal_parse(u16, text[dot + 1 ..]) orelse return error.ResponseInvalid;

        if (major >= 100) return error.ResponseInvalid;

        const result = Version{ .major = major, .minor = minor };

        assert(dot > 0);

        return result;
    }

    pub fn order(version: Version, other: *const Version) std.math.Order {
        assert(version.major < 100);
        assert(other.major < 100);

        const major = std.math.order(version.major, other.major);
        if (major != .eq) return major;
        return std.math.order(version.minor, other.minor);
    }
};

pub const ContentKind = enum {
    json,
    multiplexed,
    other,
    raw,
};

pub const Head = struct {
    api_version: Short,
    builder_version: Short,
    chunked: bool,
    content_kind: ContentKind,
    content_length: ?u64,
    experimental: bool,
    os_type: Short,
    path_stat: Text,
    status: u16,
    swarm: Short,
    upgrade: bool,
    websocket_accept: Short,

    pub const empty: Head = .{
        .api_version = .empty,
        .builder_version = .empty,
        .chunked = false,
        .content_kind = .other,
        .content_length = null,
        .experimental = false,
        .os_type = .empty,
        .path_stat = .empty,
        .status = 0,
        .swarm = .empty,
        .upgrade = false,
        .websocket_accept = .empty,
    };

    pub fn success(head: *const Head) bool {
        assert(head.status >= 100);
        assert(head.status < 600);

        if (head.status == 304) return true;
        return head.status < 400;
    }
};

const HeaderName = enum {
    api_version,
    builder_version,
    connection,
    content_length,
    content_type,
    docker_experimental,
    ostype,
    sec_websocket_accept,
    swarm,
    transfer_encoding,
    upgrade,
    x_docker_container_path_stat,
};

pub fn head_parse(text: []const u8, head: *Head) Error!void {
    assert(text.len <= head_bytes_max);
    assert(head_bytes_max <= std.math.maxInt(u32));

    var lines = std.mem.splitSequence(u8, text, "\r\n");

    head.* = .empty;
    head.status = try status_parse(lines.first());

    for (0..text.len) |_| {
        const line = lines.next() orelse return error.ResponseInvalid;
        if (line.len == 0) return;

        const colon = std.mem.findScalar(u8, line, ':') orelse return error.ResponseInvalid;
        if (colon == 0) return error.ResponseInvalid;

        try header_apply(head, &.{
            .name = line[0..colon],
            .value = std.mem.trim(u8, line[colon + 1 ..], " \t"),
        });
    }

    return error.ResponseInvalid;
}

fn status_parse(line: []const u8) Error!u16 {
    assert(line.len <= head_bytes_max);

    if (!std.mem.startsWith(u8, line, "HTTP/1.")) return error.ResponseInvalid;
    if (line.len < 12) return error.ResponseInvalid;
    if (line[8] != ' ') return error.ResponseInvalid;

    if (line.len > 12) {
        if (line[12] != ' ') return error.ResponseInvalid;
    }

    const status = std.fmt.parseUnsigned(u16, line[9..12], 10) catch return error.ResponseInvalid;
    if (status < 100) return error.ResponseInvalid;
    if (status >= 600) return error.ResponseInvalid;
    return status;
}

fn header_apply(head: *Head, header: *const Header) Error!void {
    assert(header.name.len > 0);
    assert(header.value.len <= head_bytes_max);

    const value = header.value;
    const known = header_of(header.name) orelse return;

    switch (known) {
        .api_version => try short_set(&head.api_version, value),
        .builder_version => try short_set(&head.builder_version, value),
        .connection => {
            if (std.ascii.findIgnoreCase(value, "upgrade") != null) head.upgrade = true;
        },
        .content_length => {
            const length = decimal_parse(u64, value) orelse return error.ResponseInvalid;

            if (head.content_length) |existing| {
                if (existing != length) return error.ResponseInvalid;
            }

            head.content_length = length;
        },
        .content_type => head.content_kind = content_kind_of(value),
        .docker_experimental => head.experimental = std.ascii.eqlIgnoreCase(value, "true"),
        .ostype => try short_set(&head.os_type, value),
        .sec_websocket_accept => try short_set(&head.websocket_accept, value),
        .swarm => try short_set(&head.swarm, value),
        .transfer_encoding => head.chunked = std.ascii.eqlIgnoreCase(value, "chunked"),
        .upgrade => head.upgrade = true,
        .x_docker_container_path_stat => {
            head.path_stat.set(value) catch return error.ResponseInvalid;
        },
    }
}

fn header_of(name: []const u8) ?HeaderName {
    assert(name.len <= head_bytes_max);

    var lowered: [64]u8 = undefined;
    if (name.len > lowered.len) return null;

    for (name, 0..) |byte, index| {
        if (byte == '_') return null;

        lowered[index] = if (byte == '-') '_' else std.ascii.toLower(byte);
    }

    const result = std.meta.stringToEnum(HeaderName, lowered[0..name.len]);

    if (result) |header| assert(@tagName(header).len == name.len);

    return result;
}

fn short_set(target: *Short, value: []const u8) Error!void {
    assert(value.len <= head_bytes_max);
    assert(target.count <= short_value_bytes_max);

    target.set(value) catch return error.ResponseInvalid;
}

pub fn decimal_parse(comptime T: type, text: []const u8) ?T {
    comptime assert(@typeInfo(T).int.signedness == .unsigned);
    assert(text.len <= head_bytes_max);

    if (text.len == 0) return null;

    for (text) |byte| {
        if (!std.ascii.isDigit(byte)) return null;
    }

    return std.fmt.parseInt(T, text, 10) catch |err| switch (err) {
        error.InvalidCharacter, error.Overflow => null,
    };
}

fn content_kind_of(value: []const u8) ContentKind {
    assert(value.len <= head_bytes_max);

    const parameters = std.mem.findScalar(u8, value, ';') orelse value.len;
    const media = std.mem.trim(u8, value[0..parameters], " \t");

    const kinds = [_]struct { kind: ContentKind, media: []const u8 }{
        .{ .kind = .json, .media = "application/json" },
        .{ .kind = .multiplexed, .media = "application/vnd.docker.multiplexed-stream" },
        .{ .kind = .raw, .media = "application/vnd.docker.raw-stream" },
    };

    for (kinds) |entry| {
        if (std.ascii.eqlIgnoreCase(media, entry.media)) return entry.kind;
    }

    return .other;
}

const testing = std.testing;

test "a ping head carries the version, the platform, and the daemon flags" {
    const text = "HTTP/1.1 200 OK\r\nApi-Version: 1.55\r\nBuilder-Version: 2\r\n" ++
        "Docker-Experimental: false\r\nOstype: linux\r\nSwarm: inactive\r\n" ++
        "Content-Type: text/plain; charset=utf-8\r\nContent-Length: 2\r\n\r\n";

    var head: Head = undefined;

    try head_parse(text, &head);
    try testing.expectEqual(@as(u16, 200), head.status);
    try testing.expectEqualStrings("1.55", head.api_version.slice());
    try testing.expectEqualStrings("2", head.builder_version.slice());
    try testing.expectEqualStrings("linux", head.os_type.slice());
    try testing.expectEqualStrings("inactive", head.swarm.slice());
    try testing.expectEqual(@as(?u64, 2), head.content_length);
    try testing.expectEqual(ContentKind.other, head.content_kind);
    try testing.expect(!head.experimental);
    try testing.expect(head.success());
}

test "an upgraded head names the stream kind and a chunked one has no length" {
    var head: Head = undefined;

    try head_parse(
        "HTTP/1.1 101 UPGRADED\r\nContent-Type: application/vnd.docker.raw-stream\r\n" ++
            "Connection: Upgrade\r\nUpgrade: tcp\r\n\r\n",
        &head,
    );

    try testing.expectEqual(@as(u16, 101), head.status);
    try testing.expectEqual(ContentKind.raw, head.content_kind);
    try testing.expect(head.upgrade);

    try head_parse(
        "HTTP/1.1 404 Not Found\r\nContent-Type: application/json\r\n" ++
            "Transfer-Encoding: chunked\r\n\r\n",
        &head,
    );

    try testing.expect(head.chunked);
    try testing.expect(!head.success());
    try testing.expectEqual(ContentKind.json, head.content_kind);
    try testing.expectEqual(@as(?u64, null), head.content_length);
}

test "malformed heads are refused" {
    const heads = [_][]const u8{
        "SSH-2.0-OpenSSH\r\n\r\n",
        "HTTP/1.1 2x0 OK\r\n\r\n",
        "HTTP/1.1 099 Low\r\n\r\n",
        "HTTP/1.1 600 High\r\n\r\n",
        "HTTP/1.1 200 OK\r\nContent-Length: twelve\r\n\r\n",
        "HTTP/1.1",
        "HTTP/1.1 200 OK\r\nServer: x",
        "HTTP/1.1 200 OK\r\nno colon here\r\n\r\n",
        "HTTP/1.1 200 OK\r\n: empty name\r\n\r\n",
        "HTTP/1.1 +20 OK\r\n\r\n",
        "HTTP/1.1 2000 OK\r\n\r\n",
    };

    for (heads) |text| {
        var head: Head = undefined;

        try testing.expectError(error.ResponseInvalid, head_parse(text, &head));
    }
}

test "versions order by major then minor" {
    const older = try Version.parse("1.44");
    const newer = try Version.parse("1.55");

    try testing.expectEqual(std.math.Order.lt, older.order(&newer));
    try testing.expectEqual(std.math.Order.gt, newer.order(&older));
    try testing.expectEqual(std.math.Order.eq, newer.order(&newer));
    try testing.expectError(error.ResponseInvalid, Version.parse("155"));
    try testing.expectError(error.ResponseInvalid, Version.parse("1.x"));
}

const MediaCase = struct {
    kind: ContentKind,
    value: []const u8,
};

fn test_parse(headers: []const u8, head: *Head) !void {
    assert(headers.len <= head_bytes_max - 32);
    assert(headers.len == 0 or std.mem.endsWith(u8, headers, "\r\n"));

    var buffer: [head_bytes_max]u8 = undefined;
    const text = try std.mem.print(&buffer, "HTTP/1.1 200 OK\r\n{s}\r\n", .{headers});

    try head_parse(text, head);
}

fn test_value_parse(name: []const u8, value_length: u32, head: *Head) !void {
    assert(name.len > 0);
    assert(value_length <= header_value_bytes_max + 1);

    const value: [header_value_bytes_max + 1]u8 = @splat('7');
    var buffer: [header_value_bytes_max + 64]u8 = undefined;
    const headers = try std.mem.print(&buffer, "{s}: {s}\r\n", .{ name, value[0..value_length] });

    try test_parse(headers, head);
}

test "a content length is one value of plain decimal digits" {
    const refused = [_][]const u8{
        "Content-Length: +5\r\n",
        "Content-Length: -5\r\n",
        "Content-Length: 1_0\r\n",
        "Content-Length: 0x10\r\n",
        "Content-Length: 5 5\r\n",
        "Content-Length: \r\n",
        "Content-Length: 18446744073709551616\r\n",
        "Content-Length: 5\r\nContent-Length: 6\r\n",
    };

    for (refused) |headers| {
        var head: Head = undefined;

        try testing.expectError(error.ResponseInvalid, test_parse(headers, &head));
    }

    var head: Head = undefined;

    try test_parse("Content-Length: 007\r\ncontent-length: 7\r\n", &head);
    try testing.expectEqual(@as(?u64, 7), head.content_length);
}

test "a header name with an underscore is not its hyphenated namesake" {
    var head: Head = undefined;

    try test_parse(
        "Transfer_Encoding: chunked\r\nContent_Length: 7\r\nApi_Version: 1.55\r\n",
        &head,
    );

    try testing.expect(!head.chunked);
    try testing.expectEqual(@as(?u64, null), head.content_length);
    try testing.expectEqual(@as(u32, 0), head.api_version.count);
}

test "a media type is known by its name, whatever its case or its parameters" {
    const cases = [_]MediaCase{
        .{ .kind = .raw, .value = "application/vnd.docker.raw-stream\t; charset=utf-8" },
        .{ .kind = .json, .value = "Application/JSON ;charset=utf-8" },
        .{ .kind = .multiplexed, .value = "application/vnd.docker.multiplexed-stream" },
        .{ .kind = .other, .value = "application/jsonl" },
    };

    for (cases) |case| {
        var buffer: [128]u8 = undefined;
        const headers = try std.mem.print(&buffer, "Content-Type: {s}\r\n", .{case.value});
        var head: Head = undefined;

        try test_parse(headers, &head);
        try testing.expectEqual(case.kind, head.content_kind);
    }
}

test "a version is two decimal numbers with a major below one hundred" {
    const refused = [_][]const u8{
        "",
        ".",
        "1.",
        ".44",
        "+1.44",
        "1.+44",
        "1_0.44",
        "1.4_4",
        "1.44.0",
        "1.65536",
        "100.0",
    };

    for (refused) |text| {
        try testing.expectError(error.ResponseInvalid, Version.parse(text));
    }

    const highest = try Version.parse("99.65535");
    const lowest = try Version.parse("0.0");

    try testing.expectEqual(std.math.Order.gt, highest.order(&lowest));
    try testing.expectEqual(std.math.Order.lt, lowest.order(&highest));
}

test "the first and the last status are accepted with or without a reason" {
    var head: Head = undefined;

    try head_parse("HTTP/1.1 100\r\n\r\n", &head);
    try testing.expectEqual(@as(u16, 100), head.status);
    try head_parse("HTTP/1.0 599 \r\n\r\n", &head);
    try testing.expectEqual(@as(u16, 599), head.status);
}

test "a known value at its limit is kept and one byte more refuses the head" {
    var head: Head = undefined;

    try test_value_parse("Api-Version", short_value_bytes_max, &head);
    try testing.expectEqual(short_value_bytes_max, head.api_version.count);
    try test_value_parse("X-Docker-Container-Path-Stat", header_value_bytes_max, &head);
    try testing.expectEqual(header_value_bytes_max, head.path_stat.count);

    try testing.expectError(
        error.ResponseInvalid,
        test_value_parse("Api-Version", short_value_bytes_max + 1, &head),
    );

    try testing.expectError(
        error.ResponseInvalid,
        test_value_parse("X-Docker-Container-Path-Stat", header_value_bytes_max + 1, &head),
    );
}

test "a parse keeps nothing from the head before it" {
    var head: Head = undefined;

    try test_parse(
        "Upgrade: tcp\r\nTransfer-Encoding: chunked\r\nContent-Length: 3\r\n" ++
            "Api-Version: 1.55\r\nDocker-Experimental: true\r\nContent-Type: application/json\r\n",
        &head,
    );

    try test_parse("", &head);
    try testing.expect(!head.upgrade);
    try testing.expect(!head.chunked);
    try testing.expect(!head.experimental);
    try testing.expectEqual(@as(?u64, null), head.content_length);
    try testing.expectEqual(@as(u32, 0), head.api_version.count);
    try testing.expectEqual(ContentKind.other, head.content_kind);
}
