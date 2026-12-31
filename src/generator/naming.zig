const std = @import("std");

const assert = std.debug.assert;

pub const word_bytes_max: u32 = 64;
pub const word_count_max: u32 = 16;

pub const Error = error{
    NameInvalid,
    WriteFailed,
};

const Expansion = struct {
    long: []const []const u8,
    short: []const u8,
};

const Override = struct {
    key: []const u8,
    name: []const u8,
};

const acronyms = [_][]const u8{
    "abi",
    "ack",
    "aes",
    "api",
    "ascii",
    "cli",
    "cpu",
    "crc",
    "css",
    "csv",
    "db",
    "dns",
    "eof",
    "fd",
    "ffi",
    "gc",
    "gpu",
    "html",
    "http",
    "https",
    "id",
    "io",
    "ip",
    "ipc",
    "jit",
    "json",
    "jwt",
    "lru",
    "lsm",
    "mac",
    "md5",
    "nak",
    "os",
    "pid",
    "ram",
    "rpc",
    "rsa",
    "sdk",
    "sha",
    "sql",
    "ssh",
    "ssl",
    "tcp",
    "tls",
    "toml",
    "ttl",
    "udp",
    "ui",
    "uri",
    "url",
    "utf",
    "uuid",
    "xml",
    "yaml",
};

const expansions = [_]Expansion{
    .{ .short = "abs", .long = &.{"absolute"} },
    .{ .short = "acc", .long = &.{"accumulator"} },
    .{ .short = "addr", .long = &.{"address"} },
    .{ .short = "adj", .long = &.{"adjustment"} },
    .{ .short = "arch", .long = &.{"architecture"} },
    .{ .short = "arg", .long = &.{"argument"} },
    .{ .short = "args", .long = &.{"arguments"} },
    .{ .short = "attr", .long = &.{"attribute"} },
    .{ .short = "attrs", .long = &.{"attributes"} },
    .{ .short = "auth", .long = &.{"authentication"} },
    .{ .short = "blkio", .long = &.{ "block", "io" } },
    .{ .short = "buf", .long = &.{"buffer"} },
    .{ .short = "cap", .long = &.{"capability"} },
    .{ .short = "cfg", .long = &.{"configuration"} },
    .{ .short = "cmd", .long = &.{"command"} },
    .{ .short = "cnt", .long = &.{"count"} },
    .{ .short = "conf", .long = &.{"configuration"} },
    .{ .short = "ctx", .long = &.{"context"} },
    .{ .short = "cur", .long = &.{"current"} },
    .{ .short = "curr", .long = &.{"current"} },
    .{ .short = "desc", .long = &.{"description"} },
    .{ .short = "dest", .long = &.{"destination"} },
    .{ .short = "dir", .long = &.{"directory"} },
    .{ .short = "dirs", .long = &.{"directories"} },
    .{ .short = "dst", .long = &.{"destination"} },
    .{ .short = "elem", .long = &.{"element"} },
    .{ .short = "env", .long = &.{"environment"} },
    .{ .short = "err", .long = &.{"error"} },
    .{ .short = "evt", .long = &.{"event"} },
    .{ .short = "exec", .long = &.{"execution"} },
    .{ .short = "expr", .long = &.{"expression"} },
    .{ .short = "ext", .long = &.{"extension"} },
    .{ .short = "fmt", .long = &.{"format"} },
    .{ .short = "fs", .long = &.{"filesystem"} },
    .{ .short = "gen", .long = &.{"generate"} },
    .{ .short = "hdr", .long = &.{"header"} },
    .{ .short = "idx", .long = &.{"index"} },
    .{ .short = "img", .long = &.{"image"} },
    .{ .short = "impl", .long = &.{"implementation"} },
    .{ .short = "info", .long = &.{"information"} },
    .{ .short = "init", .long = &.{"initializer"} },
    .{ .short = "inst", .long = &.{"instance"} },
    .{ .short = "iter", .long = &.{"iterator"} },
    .{ .short = "lb", .long = &.{ "load", "balancer" } },
    .{ .short = "len", .long = &.{"length"} },
    .{ .short = "lst", .long = &.{"list"} },
    .{ .short = "mem", .long = &.{"memory"} },
    .{ .short = "mgr", .long = &.{"manager"} },
    .{ .short = "mod", .long = &.{"module"} },
    .{ .short = "msg", .long = &.{"message"} },
    .{ .short = "msgs", .long = &.{"messages"} },
    .{ .short = "num", .long = &.{"number"} },
    .{ .short = "obj", .long = &.{"object"} },
    .{ .short = "opt", .long = &.{"option"} },
    .{ .short = "opts", .long = &.{"options"} },
    .{ .short = "param", .long = &.{"parameter"} },
    .{ .short = "params", .long = &.{"parameters"} },
    .{ .short = "pkg", .long = &.{"package"} },
    .{ .short = "pos", .long = &.{"position"} },
    .{ .short = "prev", .long = &.{"previous"} },
    .{ .short = "proc", .long = &.{"process"} },
    .{ .short = "prop", .long = &.{"property"} },
    .{ .short = "props", .long = &.{"properties"} },
    .{ .short = "proto", .long = &.{"protocol"} },
    .{ .short = "ptr", .long = &.{"pointer"} },
    .{ .short = "recv", .long = &.{"receive"} },
    .{ .short = "ref", .long = &.{"reference"} },
    .{ .short = "refs", .long = &.{"references"} },
    .{ .short = "repo", .long = &.{"repository"} },
    .{ .short = "req", .long = &.{"request"} },
    .{ .short = "res", .long = &.{"result"} },
    .{ .short = "resp", .long = &.{"response"} },
    .{ .short = "rw", .long = &.{ "read", "write" } },
    .{ .short = "sep", .long = &.{"separator"} },
    .{ .short = "seq", .long = &.{"sequence"} },
    .{ .short = "shm", .long = &.{ "shared", "memory" } },
    .{ .short = "sig", .long = &.{"signature"} },
    .{ .short = "spec", .long = &.{"specification"} },
    .{ .short = "src", .long = &.{"source"} },
    .{ .short = "stats", .long = &.{"statistics"} },
    .{ .short = "str", .long = &.{"string"} },
    .{ .short = "sync", .long = &.{"synchronize"} },
    .{ .short = "tmp", .long = &.{"temporary"} },
    .{ .short = "txt", .long = &.{"text"} },
    .{ .short = "typ", .long = &.{"type"} },
    .{ .short = "usr", .long = &.{"user"} },
    .{ .short = "val", .long = &.{"value"} },
    .{ .short = "vals", .long = &.{"values"} },
    .{ .short = "var", .long = &.{"variable"} },
    .{ .short = "vars", .long = &.{"variables"} },
    .{ .short = "vec", .long = &.{"vector"} },
};

const field_overrides = [_]Override{
    .{ .key = "BlkioDeviceReadIOps", .name = "block_io_device_read_iops" },
    .{ .key = "BlkioDeviceWriteIOps", .name = "block_io_device_write_iops" },
    .{ .key = "Domainname", .name = "domain_name" },
    .{ .key = "Err", .name = "error_message" },
    .{ .key = "Error", .name = "error_message" },
    .{ .key = "IOMaximumBandwidth", .name = "io_bandwidth_maximum" },
    .{ .key = "IOMaximumIOps", .name = "io_operations_maximum" },
    .{ .key = "NCPU", .name = "cpu_count" },
    .{ .key = "NEventsListener", .name = "event_listener_count" },
    .{ .key = "NFd", .name = "file_descriptor_count" },
    .{ .key = "NGoroutines", .name = "goroutine_count" },
    .{ .key = "ResolvConfPath", .name = "resolver_configuration_path" },
    .{ .key = "SecurityOpt", .name = "security_options" },
    .{ .key = "StorageOpt", .name = "storage_options" },
    .{ .key = "Test", .name = "test_command" },
    .{ .key = "Type", .name = "kind" },
    .{ .key = "commitbytes", .name = "commit_bytes" },
    .{ .key = "commitpeakbytes", .name = "commit_peak_bytes" },
    .{ .key = "error", .name = "error_message" },
    .{ .key = "identitytoken", .name = "identity_token" },
    .{ .key = "num_procs", .name = "process_count" },
    .{ .key = "op", .name = "operation" },
    .{ .key = "precpu_stats", .name = "cpu_statistics_previous" },
    .{ .key = "privateworkingset", .name = "private_working_set" },
    .{ .key = "registrytoken", .name = "registry_token" },
    .{ .key = "serveraddress", .name = "server_address" },
    .{ .key = "type", .name = "kind" },
};

const keywords = [_][]const u8{
    "addrspace",
    "align",
    "allowzero",
    "and",
    "anyframe",
    "anytype",
    "asm",
    "break",
    "callconv",
    "catch",
    "comptime",
    "const",
    "continue",
    "defer",
    "else",
    "enum",
    "errdefer",
    "error",
    "export",
    "extern",
    "false",
    "fn",
    "for",
    "if",
    "inline",
    "linksection",
    "noalias",
    "noinline",
    "nosuspend",
    "null",
    "opaque",
    "or",
    "orelse",
    "packed",
    "pub",
    "resume",
    "return",
    "struct",
    "suspend",
    "switch",
    "test",
    "threadlocal",
    "true",
    "try",
    "type",
    "undefined",
    "union",
    "unreachable",
    "var",
    "volatile",
    "while",
};

const qualifiers = [_][]const u8{
    "average",
    "current",
    "first",
    "initial",
    "last",
    "max",
    "maximum",
    "mean",
    "min",
    "minimum",
    "new",
    "next",
    "old",
    "previous",
    "sum",
    "total",
};

const separators = "_-. /:@";

pub const Word = struct {
    buffer: [word_bytes_max]u8,
    count: u32,

    fn slice(word: *const Word) []const u8 {
        assert(word.count > 0);
        assert(word.count <= word_bytes_max);

        return word.buffer[0..word.count];
    }
};

pub const Words = struct {
    count: u32,
    items: [word_count_max]Word,

    pub fn split(words: *Words, text: []const u8) Error!void {
        assert(text.len > 0);
        assert(text.len <= word_bytes_max * word_count_max);

        words.count = 0;

        var start: u32 = 0;
        var index: u32 = 0;

        while (index < text.len) : (index += 1) {
            if (std.mem.findScalar(u8, separators, text[index]) != null) {
                if (index > start) try words.push(text[start..index]);

                start = index + 1;

                continue;
            }

            if (index > start) {
                if (word_break_is(text, index)) {
                    try words.push(text[start..index]);

                    start = index;
                }
            }
        }

        if (text.len > start) try words.push(text[start..]);
        if (words.count == 0) return error.NameInvalid;

        words.plurals_merge();
    }

    fn plural_split_is(words: *const Words, index: u32) bool {
        assert(index + 1 < words.count);
        assert(words.count <= word_count_max);

        const head = &words.items[index];
        const tail = &words.items[index + 1];

        if (head.count != 1) return false;
        if (tail.count != 2) return false;
        if (!std.ascii.isUpper(head.buffer[0])) return false;
        if (!std.ascii.isUpper(tail.buffer[0])) return false;
        return tail.buffer[1] == 's';
    }

    fn plurals_merge(words: *Words) void {
        assert(words.count > 0);
        assert(words.count <= word_count_max);

        var index: u32 = 0;

        while (index + 1 < words.count) : (index += 1) {
            if (!words.plural_split_is(index)) continue;

            const head = &words.items[index];
            const tail = &words.items[index + 1];

            head.buffer[head.count] = tail.buffer[0];

            head.buffer[head.count + 1] = tail.buffer[1];
            head.count += 2;

            std.mem.copyForwards(
                Word,
                words.items[index + 1 .. words.count - 1],
                words.items[index + 2 .. words.count],
            );

            words.count -= 1;
        }
    }

    fn push(words: *Words, text: []const u8) Error!void {
        assert(text.len > 0);
        assert(words.count <= word_count_max);

        if (words.count == word_count_max) return error.NameInvalid;
        if (text.len > word_bytes_max) return error.NameInvalid;

        const word = &words.items[words.count];

        @memcpy(word.buffer[0..text.len], text);
        word.count = @intCast(text.len);
        words.count += 1;
    }

    fn lower(words: *Words) void {
        assert(words.count > 0);
        assert(words.count <= word_count_max);

        for (words.items[0..words.count]) |*word| {
            for (word.buffer[0..word.count]) |*byte| byte.* = std.ascii.toLower(byte.*);
        }
    }
};

fn word_break_is(text: []const u8, cut: u32) bool {
    assert(cut > 0);
    assert(cut < text.len);

    const current = text[cut];
    const before = text[cut - 1];

    if (!std.ascii.isUpper(current)) return false;
    if (std.ascii.isLower(before)) return true;
    if (cut + 1 >= text.len) return false;

    const follows = text[cut + 1];
    if (!std.ascii.isLower(follows)) return false;
    if (std.ascii.isDigit(before)) return true;
    if (!std.ascii.isUpper(before)) return false;
    if (follows != 'v') return true;
    if (cut + 2 >= text.len) return true;
    return !std.ascii.isDigit(text[cut + 2]);
}

pub fn field_name_write(writer: *std.Io.Writer, key: []const u8) Error!void {
    assert(key.len > 0);
    assert(writer.buffer.len > 0);

    for (field_overrides) |override| {
        if (std.mem.eql(u8, override.key, key)) {
            writer.writeAll(override.name) catch return error.WriteFailed;

            return;
        }
    }

    try snake_write(writer, key);
}

pub fn snake_write(writer: *std.Io.Writer, text: []const u8) Error!void {
    assert(text.len > 0);
    assert(writer.buffer.len > 0);

    var words: Words = undefined;

    try words.split(text);

    words.lower();

    var leading_count: u32 = 0;

    for (words.items[0 .. words.count - 1]) |*word| {
        if (!qualifier_is(word.slice())) break;

        leading_count += 1;
    }

    var ordered: [word_count_max * 2][]const u8 = undefined;
    var ordered_count: u32 = 0;

    for (0..words.count) |position| {
        const index = (position + leading_count) % words.count;
        const word = words.items[index].slice();
        const parts = if (expansion_of(word)) |expansion| expansion else &.{word};
        if (parts.len > ordered.len - ordered_count) return error.NameInvalid;

        @memcpy(ordered[ordered_count..][0..parts.len], parts);
        ordered_count += @intCast(parts.len);
    }

    assert(ordered_count >= words.count);

    try parts_write(writer, ordered[0..ordered_count]);
}

fn parts_write(writer: *std.Io.Writer, parts: []const []const u8) Error!void {
    assert(parts.len > 0);
    assert(parts.len <= word_count_max * 2);

    const start = writer.end;

    for (parts, 0..) |part, index| {
        if (index > 0) writer.writeByte('_') catch return error.WriteFailed;

        writer.writeAll(part) catch return error.WriteFailed;
    }

    const written = writer.buffered()[start..];

    assert(written.len > 0);

    if (keyword_is(written)) writer.writeAll("_value") catch return error.WriteFailed;
    if (std.ascii.isDigit(written[0])) return error.NameInvalid;
}

fn expansion_of(word: []const u8) ?[]const []const u8 {
    assert(word.len > 0);
    assert(word.len <= word_bytes_max);

    for (&expansions) |*expansion| {
        if (std.mem.eql(u8, expansion.short, word)) return expansion.long;
    }

    return null;
}

fn qualifier_is(word: []const u8) bool {
    assert(word.len > 0);
    assert(word.len <= word_bytes_max);

    for (qualifiers) |qualifier| {
        if (std.mem.eql(u8, qualifier, word)) return true;
    }

    return false;
}

pub fn keyword_is(name: []const u8) bool {
    assert(name.len > 0);
    assert(name.len <= word_bytes_max * word_count_max);

    for (keywords) |keyword| {
        if (std.mem.eql(u8, keyword, name)) return true;
    }

    return false;
}

pub fn type_name_write(writer: *std.Io.Writer, parts: []const []const u8) Error!void {
    assert(parts.len > 0);
    assert(parts.len <= 8);

    for (parts) |part| {
        var words: Words = undefined;

        try words.split(part);

        for (words.items[0..words.count]) |*word| {
            try title_word_write(writer, word.slice());
        }
    }
}

fn title_word_write(writer: *std.Io.Writer, word: []const u8) Error!void {
    assert(word.len > 0);
    assert(word.len <= word_bytes_max);

    var lowered: [word_bytes_max]u8 = undefined;
    const lower = std.ascii.lowerString(&lowered, word);
    const acronym_length = acronym_length_of(lower);
    const start = writer.end;

    if (acronym_length > 0) {
        for (word[0..acronym_length]) |byte| {
            writer.writeByte(std.ascii.toUpper(byte)) catch return error.WriteFailed;
        }

        writer.writeAll(lower[acronym_length..]) catch return error.WriteFailed;
    } else {
        writer.writeByte(std.ascii.toUpper(word[0])) catch return error.WriteFailed;
        writer.writeAll(word[1..]) catch return error.WriteFailed;
    }

    assert(writer.end - start == word.len);
}

fn acronym_length_of(word: []const u8) u32 {
    assert(word.len > 0);
    assert(word.len <= word_bytes_max);

    var result: u32 = 0;

    if (acronym_listed(word)) {
        result = @intCast(word.len);
    } else {
        if (acronym_plural_is(word)) result = @intCast(word.len - 1);
    }

    assert(result <= word.len);

    return result;
}

fn acronym_plural_is(word: []const u8) bool {
    assert(word.len > 0);
    assert(word.len <= word_bytes_max);

    if (word.len < 3) return false;
    if (word[word.len - 1] != 's') return false;
    return acronym_listed(word[0 .. word.len - 1]);
}

fn acronym_listed(word: []const u8) bool {
    assert(word.len > 0);
    assert(word.len <= word_bytes_max);

    for (acronyms) |acronym| {
        if (std.mem.eql(u8, acronym, word)) return true;
    }

    return false;
}

pub const Tag = struct {
    prefix: []const u8,
    value: []const u8,
};

pub fn tag_name_write(writer: *std.Io.Writer, tag: *const Tag) Error!void {
    assert(tag.prefix.len <= word_bytes_max);
    assert(tag.value.len <= std.math.maxInt(u32));

    if (tag.value.len > word_bytes_max * word_count_max) return error.NameInvalid;

    if (tag.value.len == 0) {
        writer.writeAll("empty") catch return error.WriteFailed;

        return;
    }

    var normalized_buffer: [word_bytes_max * word_count_max]u8 = undefined;
    var normalized: std.Io.Writer = .fixed(&normalized_buffer);

    if (std.ascii.isDigit(tag.value[0])) {
        if (tag.prefix.len == 0) return error.NameInvalid;

        normalized.print("{s}_", .{tag.prefix}) catch return error.NameInvalid;
    }

    for (tag.value) |byte| {
        const kept = if (std.ascii.isAlphanumeric(byte)) byte else '_';

        normalized.writeByte(kept) catch return error.NameInvalid;
    }

    const text = std.mem.trim(u8, normalized.buffered(), "_");
    if (text.len == 0) return error.NameInvalid;

    try snake_write(writer, text);
}

const testing = std.testing;

const SnakeCase = struct {
    expected: []const u8,
    key: []const u8,
};

const TypeCase = struct {
    expected: []const u8,
    parts: []const []const u8,
};

test "JSON keys become snake case with abbreviations expanded and qualifiers last" {
    const cases = [_]SnakeCase{
        .{ .expected = "host_config", .key = "HostConfig" },
        .{ .expected = "ip_address", .key = "IPAddress" },
        .{ .expected = "ipv6_gateway", .key = "IPv6Gateway" },
        .{ .expected = "global_ipv6_address", .key = "GlobalIPv6Address" },
        .{ .expected = "cpu_shares", .key = "CpuShares" },
        .{ .expected = "kernel_memory_tcp", .key = "KernelMemoryTCP" },
        .{ .expected = "environment", .key = "Env" },
        .{ .expected = "command", .key = "Cmd" },
        .{ .expected = "concurrency_max", .key = "MaxConcurrency" },
        .{ .expected = "api_version_min", .key = "MinAPIVersion" },
        .{ .expected = "retry_count_maximum", .key = "MaximumRetryCount" },
        .{ .expected = "memory_total", .key = "MemTotal" },
        .{ .expected = "size_read_write", .key = "SizeRw" },
        .{ .expected = "size_root_filesystem", .key = "SizeRootFs" },
        .{ .expected = "block_io_weight", .key = "BlkioWeight" },
        .{ .expected = "progress_detail", .key = "progressDetail" },
        .{ .expected = "cpu_count", .key = "NCPU" },
        .{ .expected = "kind", .key = "Type" },
        .{ .expected = "shared_size", .key = "shared-size" },
        .{ .expected = "repository_tags", .key = "RepoTags" },
        .{ .expected = "execution_ids", .key = "ExecIDs" },
        .{ .expected = "link_local_ips", .key = "LinkLocalIPs" },
        .{ .expected = "external_cas", .key = "ExternalCAs" },
    };

    var buffer: [256]u8 = undefined;

    for (cases) |case| {
        var writer: std.Io.Writer = .fixed(&buffer);

        try field_name_write(&writer, case.key);
        try testing.expectEqualStrings(case.expected, writer.buffered());
    }
}

test "type names keep acronyms upper case" {
    const cases = [_]TypeCase{
        .{
            .expected = "ContainerSummaryHostConfig",
            .parts = &.{ "ContainerSummary", "HostConfig" },
        },
        .{ .expected = "ContainerCPUStats", .parts = &.{ "Container", "cpu_stats" } },
        .{ .expected = "IDResponse", .parts = &.{"IdResponse"} },
        .{ .expected = "IPAMConfig", .parts = &.{"IPAMConfig"} },
        .{ .expected = "ContainerPIDsStats", .parts = &.{"ContainerPidsStats"} },
    };

    var buffer: [256]u8 = undefined;

    for (cases) |case| {
        var writer: std.Io.Writer = .fixed(&buffer);

        try type_name_write(&writer, case.parts);
        try testing.expectEqualStrings(case.expected, writer.buffered());
    }
}

test "enum values become tags, with the empty string and keywords renamed" {
    const cases = [_]SnakeCase{
        .{ .expected = "unless_stopped", .key = "unless-stopped" },
        .{ .expected = "empty", .key = "" },
        .{ .expected = "error_value", .key = "error" },
        .{ .expected = "linux_amd64", .key = "linux/amd64" },
        .{ .expected = "version_2", .key = "2" },
    };

    var buffer: [64]u8 = undefined;

    for (cases) |case| {
        var writer: std.Io.Writer = .fixed(&buffer);

        try tag_name_write(&writer, &.{ .prefix = "version", .value = case.key });
        try testing.expectEqualStrings(case.expected, writer.buffered());
    }
}
