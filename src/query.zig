const std = @import("std");

const json = @import("json");

const assert = std.debug.assert;

const encode_options: json.EncodeOptions = .{ .null_members = .omitted };

const writer_options: json.Writer.Options = .{
    .indent = 2,
    .layout = .compact,
    .non_finite = .refused,
    .notation = .ecmascript,
    .utf8 = .trusted,
};

pub const Error = error{
    RequestInvalid,
    RequestTooLarge,
};

const EncodeFailure = error{
    DepthExceeded,
    EnumerationUnrecognized,
    FloatNonFinite,
    RawMalformed,
    WriteFailed,
};

pub const Format = enum {
    json,
    json_repeated,
    plain,
    repeated,
};

const Alphabet = enum {
    path,
    query,

    fn unescaped(alphabet: Alphabet) []const u8 {
        const result = switch (alphabet) {
            .path => "-._~!$&'()*+,;=:@/",
            .query => "-._~",
        };

        assert(result.len >= 4);

        return result;
    }
};

const Pair = struct {
    name: []const u8,
    value: []const u8,
};

pub const Target = struct {
    count: u32,
    scratch: []u8,
    writer: *std.Io.Writer,

    pub fn init(writer: *std.Io.Writer, scratch: []u8) Target {
        assert(writer.buffer.len > 0);
        assert(scratch.len > 0);

        return .{ .count = 0, .scratch = scratch, .writer = writer };
    }

    fn pair(target: *Target, pair_written: *const Pair) Error!void {
        assert(pair_written.name.len > 0);
        assert(target.writer.buffer.len > 0);

        const separator: u8 = if (target.count == 0) '?' else '&';

        target.writer.writeByte(separator) catch return error.RequestTooLarge;
        try escape_write(target.writer, pair_written.name, .query);
        target.writer.writeByte('=') catch return error.RequestTooLarge;
        try escape_write(target.writer, pair_written.value, .query);

        target.count += 1;
    }

    fn pair_json(target: *Target, comptime T: type, name: []const u8, value: *const T) Error!void {
        assert(name.len > 0);
        assert(target.scratch.len > 0);

        const encoded = try json_encode(T, target.scratch, value);

        try target.pair(&.{ .name = name, .value = encoded });
    }
};

pub fn json_encode(comptime T: type, buffer: []u8, value: *const T) Error![]const u8 {
    assert(buffer.len > 0);
    assert(buffer.len <= std.math.maxInt(u32));

    var sink: std.Io.Writer = .fixed(buffer);
    var writer: json.Writer = .init(&sink, writer_options);

    json.encode(T, &writer, value, encode_options) catch |err| {
        const failure: EncodeFailure = err;

        return switch (failure) {
            error.DepthExceeded, error.WriteFailed => error.RequestTooLarge,
            error.EnumerationUnrecognized,
            error.FloatNonFinite,
            error.RawMalformed,
            => error.RequestInvalid,
        };
    };

    writer.finish();

    const encoded = sink.buffered();

    assert(encoded.len > 0);

    return encoded;
}

pub fn path_write(
    writer: *std.Io.Writer,
    template: []const u8,
    values: []const []const u8,
) Error!void {
    assert(template.len > 0);
    assert(template[0] == '/');
    assert(values.len == std.mem.countScalar(u8, template, '{'));

    var index: u32 = 0;
    var value_index: u32 = 0;

    while (index < template.len) : (index += 1) {
        if (template[index] != '{') {
            writer.writeByte(template[index]) catch return error.RequestTooLarge;

            continue;
        }

        const close = std.mem.findScalarPos(u8, template, index, '}');

        assert(close != null);
        assert(value_index < values.len);
        assert(values[value_index].len > 0);

        try escape_write(writer, values[value_index], .path);

        value_index += 1;
        index = @intCast(close.?);
    }

    assert(value_index == values.len);
}

pub fn write(comptime T: type, query: *const T, target: *Target) Error!void {
    comptime assert(@hasDecl(T, "query"));
    assert(target.scratch.len > 0);

    inline for (@typeInfo(T).@"struct".field_names) |name| {
        const Field = @FieldType(T, name);
        const format: Format = @field(T.query, name).format;
        const parameter: []const u8 = @field(T.query, name).name;
        const field = &@field(query, name);

        if (comptime json.shape_of(Field) == .optional) {
            const Child = @typeInfo(Field).optional.child;

            if (field.*) |*value| try parameter_write(Child, format, parameter, value, target);
        } else {
            try parameter_write(Field, format, parameter, field, target);
        }
    }
}

fn parameter_write(
    comptime T: type,
    comptime format: Format,
    name: []const u8,
    value: *const T,
    target: *Target,
) Error!void {
    comptime assert(json.shape_of(T) != .optional);
    assert(name.len > 0);

    switch (format) {
        .json => try target.pair_json(T, name, value),
        .json_repeated => {
            const Element = @typeInfo(T).pointer.child;

            for (value.*) |*item| try target.pair_json(Element, name, item);
        },
        .plain => {
            var buffer: [32]u8 = undefined;

            try target.pair(&.{ .name = name, .value = try scalar_text(T, value, &buffer) });
        },
        .repeated => {
            for (value.*) |item| try target.pair(&.{ .name = name, .value = item });
        },
    }
}

fn scalar_text(comptime T: type, value: *const T, buffer: *[32]u8) Error![]const u8 {
    comptime assert(@sizeOf(T) > 0);
    assert(buffer.len == 32);

    switch (comptime json.shape_of(T)) {
        .boolean => return if (value.*) "1" else "0",
        .integer => return std.mem.print(buffer, "{d}", .{value.*}) catch error.RequestTooLarge,
        .string => return value.*,
        else => @compileError("a plain query parameter is a boolean, an integer, or a string"),
    }
}

fn escape_write(writer: *std.Io.Writer, text: []const u8, alphabet: Alphabet) Error!void {
    assert(text.len <= std.math.maxInt(u32));
    assert(writer.buffer.len > 0);
    assert(alphabet.unescaped().len > 0);

    for (text, 0..) |byte, index| {
        if (escape_needed(text, @intCast(index), alphabet)) {
            writer.print("%{X:0>2}", .{byte}) catch return error.RequestTooLarge;
        } else {
            writer.writeByte(byte) catch return error.RequestTooLarge;
        }
    }
}

fn escape_needed(text: []const u8, index: u32, alphabet: Alphabet) bool {
    assert(index < text.len);
    assert(alphabet.unescaped().len > 0);

    const byte = text[index];
    if (std.ascii.isAlphanumeric(byte)) return false;
    return std.mem.findScalar(u8, alphabet.unescaped(), byte) == null;
}

const testing = std.testing;

const TestPlatform = struct {
    architecture: ?[]const u8 = null,
    os: ?[]const u8 = null,

    pub const json = .{ .architecture = "architecture", .os = "os" };
};

const TestQuery = struct {
    all: ?bool = null,
    changes: ?[]const []const u8 = null,
    filters: ?[]const json.EntryType([]const []const u8) = null,
    height: i64,
    platforms: ?[]const TestPlatform = null,
    tag: ?[]const u8 = null,

    pub const query = .{
        .all = .{ .format = .plain, .name = "all" },
        .changes = .{ .format = .repeated, .name = "changes" },
        .filters = .{ .format = .json, .name = "filters" },
        .height = .{ .format = .plain, .name = "h" },
        .platforms = .{ .format = .json_repeated, .name = "platforms" },
        .tag = .{ .format = .plain, .name = "t" },
    };
};

const TestKind = enum {
    counter,
    gauge,
    unrecognized,
};

const TestReading = struct {
    kind: TestKind = .gauge,
    name: []const u8 = "",
    raw: json.Raw = .{},
    value: f64 = 0,
};

test "path parameters are escaped while separators in image names survive" {
    var buffer: [128]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);

    try path_write(&writer, "/images/{name}/json", &.{"localhost:5000/team/app@sha256:ab cd?#"});

    try testing.expectEqualStrings(
        "/images/localhost:5000/team/app@sha256:ab%20cd%3F%23/json",
        writer.buffered(),
    );
}

test "only the set parameters are written, each in its declared format" {
    var buffer: [512]u8 = undefined;
    var scratch: [256]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);
    var target: Target = .init(&writer, &scratch);

    const query = TestQuery{
        .all = true,
        .changes = &.{ "ENV A=1", "CMD x" },
        .filters = &.{.{ .key = "status", .value = &.{"running"} }},
        .height = 40,
        .platforms = &.{ .{ .os = "linux" }, .{ .architecture = "arm64", .os = "linux" } },
    };

    try write(TestQuery, &query, &target);

    try testing.expectEqualStrings(
        "?all=1&changes=ENV%20A%3D1&changes=CMD%20x" ++
            "&filters=%7B%22status%22%3A%5B%22running%22%5D%7D&h=40" ++
            "&platforms=%7B%22os%22%3A%22linux%22%7D" ++
            "&platforms=%7B%22architecture%22%3A%22arm64%22%2C%22os%22%3A%22linux%22%7D",
        writer.buffered(),
    );

    try testing.expectEqual(@as(u32, 7), target.count);
}

test "a query with nothing set writes nothing" {
    var buffer: [64]u8 = undefined;
    var scratch: [64]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);
    var target: Target = .init(&writer, &scratch);
    const query = TestQuery{ .height = 0 };

    try write(TestQuery, &query, &target);
    try testing.expectEqualStrings("?h=0", writer.buffered());
}

test "a query that does not fit is refused" {
    var buffer: [16]u8 = undefined;
    var scratch: [64]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);
    var target: Target = .init(&writer, &scratch);
    const query = TestQuery{ .height = 1, .tag = "a-long-tag-value" };
    const written = write(TestQuery, &query, &target);

    try testing.expectError(error.RequestTooLarge, written);
}

test "a value longer than the whole request head is refused rather than asserted" {
    var buffer: [64]u8 = undefined;
    var scratch: [256]u8 = undefined;
    const long: [buffer.len + 1]u8 = @splat('a');
    const label: [100]u8 = @splat('b');
    var writer: std.Io.Writer = .fixed(&buffer);

    try testing.expectError(error.RequestTooLarge, path_write(&writer, "/{id}", &.{&long}));

    const queries = [_]TestQuery{
        .{ .height = 1, .tag = &long },
        .{ .height = 1, .changes = &.{&long} },
        .{ .height = 1, .filters = &.{.{ .key = "label", .value = &.{&label} }} },
    };

    for (&queries) |*query| {
        writer = .fixed(&buffer);

        var target: Target = .init(&writer, &scratch);

        const written = write(TestQuery, query, &target);

        try testing.expectError(error.RequestTooLarge, written);
    }
}

test "integers at their extremes are written whole and empty lists write nothing" {
    var buffer: [128]u8 = undefined;
    var scratch: [64]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);
    var target: Target = .init(&writer, &scratch);

    const lowest = TestQuery{
        .all = false,
        .changes = &.{},
        .height = std.math.minInt(i64),
        .platforms = &.{},
    };

    try write(TestQuery, &lowest, &target);
    try testing.expectEqualStrings("?all=0&h=-9223372036854775808", writer.buffered());

    writer = .fixed(&buffer);
    target = .init(&writer, &scratch);

    try write(TestQuery, &.{ .height = std.math.maxInt(i64) }, &target);
    try testing.expectEqualStrings("?h=9223372036854775807", writer.buffered());
}

test "path escaping round trips and leaves no delimiter of the request line bare" {
    var prng: std.Random.DefaultPrng = .init(testing.random_seed);
    const random = prng.random();
    var raw: [64]u8 = undefined;
    var encoded: [64 * 3]u8 = undefined;

    for (0..256) |_| {
        const length = random.uintAtMost(u32, raw.len);

        random.bytes(raw[0..length]);

        var writer: std.Io.Writer = .fixed(&encoded);

        try escape_write(&writer, raw[0..length], .path);

        const written = writer.buffered();

        for (written, 0..) |byte, index| {
            try testing.expect(std.mem.findScalar(u8, " ?#\r\n\x00", byte) == null);

            if (byte == '%') {
                try testing.expect(index + 2 < written.len);
                try testing.expect(std.ascii.isHex(written[index + 1]));
                try testing.expect(std.ascii.isHex(written[index + 2]));
            }
        }

        try testing.expectEqualSlices(u8, raw[0..length], std.Uri.percentDecodeInPlace(written));
    }
}

test "percent encoding round trips through the standard URI decoder" {
    var prng: std.Random.DefaultPrng = .init(testing.random_seed);
    const random = prng.random();
    var raw: [64]u8 = undefined;
    var encoded: [64 * 3]u8 = undefined;

    for (0..256) |_| {
        const length = random.uintAtMost(u32, raw.len);

        random.bytes(raw[0..length]);

        var writer: std.Io.Writer = .fixed(&encoded);

        try escape_write(&writer, raw[0..length], .query);

        const decoded = std.Uri.percentDecodeInPlace(writer.buffered());

        try testing.expectEqualSlices(u8, raw[0..length], decoded);
    }
}

test "a value JSON cannot carry is invalid and a value past a bound is too large" {
    var buffer: [64]u8 = undefined;
    const opened: [65]u8 = @splat('[');
    const closed: [65]u8 = @splat(']');
    const deep = opened ++ closed;
    const long: [buffer.len]u8 = @splat('a');

    const invalid = [_]TestReading{
        .{ .kind = .unrecognized },
        .{ .value = std.math.nan(f64) },
        .{ .value = -std.math.inf(f64) },
        .{ .raw = .{ .text = "[1," } },
    };

    const large = [_]TestReading{
        .{ .name = &long },
        .{ .raw = .{ .text = &deep } },
    };

    for (&invalid) |*reading| {
        try testing.expectError(error.RequestInvalid, json_encode(TestReading, &buffer, reading));
    }

    for (&large) |*reading| {
        try testing.expectError(error.RequestTooLarge, json_encode(TestReading, &buffer, reading));
    }
}

test "an encoded value decodes back to itself and leaves out its empty defaults" {
    var buffer: [128]u8 = undefined;
    var region_buffer: [256]u8 = undefined;
    var region: json.Region = .init(&region_buffer);
    var decoded: TestReading = undefined;

    const reading: TestReading = .{
        .kind = .counter,
        .name = "cpu \"total\"\n",
        .raw = .{ .text = "{\"a\": [1, 2]}" },
        .value = 0.1,
    };

    const encoded = try json_encode(TestReading, &buffer, &reading);

    try json.decode(TestReading, &region, encoded, &decoded, .{ .diagnostic = null });
    try testing.expectEqual(reading.kind, decoded.kind);
    try testing.expectEqualStrings(reading.name, decoded.name);
    try testing.expectEqualStrings(reading.raw.text, decoded.raw.text);
    try testing.expectEqual(reading.value, decoded.value);

    const empty: TestReading = .{};

    try testing.expectEqualStrings(
        "{\"kind\":\"gauge\",\"name\":\"\",\"value\":0}",
        try json_encode(TestReading, &buffer, &empty),
    );
}
