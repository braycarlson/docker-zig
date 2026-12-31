const std = @import("std");

const emit = @import("emit.zig");
const schema_module = @import("schema.zig");
const yaml = @import("yaml");

const assert = std.debug.assert;

const Schema = schema_module.Schema;

const exit_failure: u8 = 1;
const exit_stale: u8 = 2;
const exit_success: u8 = 0;
const output_bytes_max: u32 = 4 * 1024 * 1024;
const source_bytes_max: u32 = 4 * 1024 * 1024;

comptime {
    assert(output_bytes_max <= std.math.maxInt(u32));
    assert(exit_failure != exit_success);
    assert(source_bytes_max <= yaml.limits.source_bytes_max);
}

const Document = yaml.DocumentType(.{
    .anchor_count_max = 64,
    .comment_count_max = null,
    .node_count_max = 1 << 16,
    .text_bytes_max = 1024 * 1024,
});

const Mode = enum {
    check,
    write,
};

const Paths = struct {
    api: []const u8,
    model: []const u8,
    specification: []const u8,
};

const Generator = struct {
    api: [output_bytes_max]u8,
    document: Document,
    emitter: emit.Emitter,
    existing: [output_bytes_max + 1]u8,
    model: [output_bytes_max]u8,
    schema: Schema,
    source: [source_bytes_max + 1]u8,
};

const Output = struct {
    content: []const u8,
    path: []const u8,
};

const Outputs = struct {
    api: []const u8,
    model: []const u8,
};

pub fn main(init: std.process.Init) u8 {
    assert(init.minimal.args.vector.len < std.math.maxInt(u32));

    const arguments = init.minimal.args.toSlice(init.arena.allocator()) catch {
        return failed("the arguments could not be read", .{});
    };

    if (arguments.len != 5) {
        return failed("usage: generator <check|write> <specification> <model> <api>", .{});
    }

    const mode = std.meta.stringToEnum(Mode, arguments[1]) orelse {
        return failed("the mode {s} is neither check nor write", .{arguments[1]});
    };

    const paths = Paths{
        .api = arguments[4],
        .model = arguments[3],
        .specification = arguments[2],
    };

    const generator = init.gpa.create(Generator) catch {
        return failed("the generator memory is unavailable", .{});
    };

    defer init.gpa.destroy(generator);

    const outputs = generate(init.io, generator, paths.specification) catch |err| {
        return failed("the specification could not be generated: {t} at {d}:{d} in {s} {s}", .{
            err,
            generator.document.diagnostic().line,
            generator.document.diagnostic().column,
            generator.schema.error_context[0],
            generator.schema.error_context[1],
        });
    };

    const code = switch (mode) {
        .check => outputs_check(init.io, generator, &paths, &outputs),
        .write => outputs_write(init.io, &paths, &outputs),
    };

    assert(code <= exit_stale);

    return code;
}

fn generate(io: std.Io, generator: *Generator, specification: []const u8) !Outputs {
    assert(specification.len > 0);
    assert(generator.source.len == source_bytes_max + 1);

    generator.schema.error_context = .{ "", "" };

    const source = try std.Io.Dir.cwd().readFile(io, specification, &generator.source);
    if (source.len > source_bytes_max) return error.SpecificationTooLarge;

    try generator.document.parse(source, .{ .schema = .core });
    try generator.schema.build(&generator.document.base);

    var model_writer: std.Io.Writer = .fixed(&generator.model);
    var api_writer: std.Io.Writer = .fixed(&generator.api);

    generator.emitter.schema = &generator.schema;
    generator.emitter.writer = &model_writer;

    try generator.emitter.model_write();

    generator.emitter.writer = &api_writer;

    try generator.emitter.api_write();

    const result = Outputs{ .api = api_writer.buffered(), .model = model_writer.buffered() };

    assert(result.api.len > 0);
    assert(result.model.len > 0);

    return result;
}

fn outputs_check(
    io: std.Io,
    generator: *Generator,
    paths: *const Paths,
    outputs: *const Outputs,
) u8 {
    assert(outputs.api.len > 0);
    assert(outputs.model.len > 0);

    const files = [_]Output{
        .{ .content = outputs.model, .path = paths.model },
        .{ .content = outputs.api, .path = paths.api },
    };

    var code = exit_success;

    for (&files) |*file| {
        if (!output_current(io, generator, file)) {
            std.debug.print("{s} is out of date; run zig build generate\n", .{file.path});

            code = exit_stale;
        }
    }

    return code;
}

fn output_current(io: std.Io, generator: *Generator, output: *const Output) bool {
    assert(output.path.len > 0);
    assert(output.content.len <= output_bytes_max);

    const existing = file_read(io, output.path, &generator.existing) catch |err| switch (err) {
        error.FileUnreadable => "",
    };

    return std.mem.eql(u8, existing, output.content);
}

fn file_read(io: std.Io, path: []const u8, target: []u8) error{FileUnreadable}![]const u8 {
    assert(path.len > 0);
    assert(target.len > 0);

    return std.Io.Dir.cwd().readFile(io, path, target) catch return error.FileUnreadable;
}

fn outputs_write(io: std.Io, paths: *const Paths, outputs: *const Outputs) u8 {
    assert(outputs.api.len > 0);
    assert(outputs.model.len > 0);

    const files = [_]Output{
        .{ .content = outputs.model, .path = paths.model },
        .{ .content = outputs.api, .path = paths.api },
    };

    for (files) |file| {
        std.Io.Dir.cwd().writeFile(io, .{
            .sub_path = file.path,
            .data = file.content,
            .flags = .{ .exclusive = false, .read = false, .truncate = true },
        }) catch |err| return failed("{s} could not be written: {t}", .{ file.path, err });
    }

    return exit_success;
}

fn failed(comptime format: []const u8, arguments: anytype) u8 {
    comptime assert(format.len > 0);
    comptime assert(@typeInfo(@TypeOf(arguments)) == .@"struct");

    std.debug.print("generator: " ++ format ++ "\n", arguments);

    return exit_failure;
}

const testing = std.testing;

const TestFile = struct {
    data: []const u8,
    name: []const u8,
};

const TestFiles = struct {
    directory: [1024]u8,
    directory_length: u32,
    temporary: testing.TmpDir,

    fn init(files: *TestFiles) !void {
        files.temporary = testing.tmpDir(.{
            .access_sub_paths = true,
            .follow_symlinks = true,
            .iterate = false,
        });

        errdefer files.temporary.cleanup();

        const directory_length = try files.temporary.dir.realPath(testing.io, &files.directory);

        files.directory_length = @intCast(directory_length);

        assert(files.directory_length > 0);
        assert(files.directory_length < files.directory.len);
    }

    fn write(files: *TestFiles, file: *const TestFile, target: []u8) ![]const u8 {
        assert(file.name.len > 0);
        assert(file.data.len <= @max(source_bytes_max, output_bytes_max) + 1);
        assert(target.len > files.directory_length + file.name.len);

        try files.temporary.dir.writeFile(testing.io, .{
            .sub_path = file.name,
            .data = file.data,
            .flags = .{ .exclusive = false, .read = false, .truncate = true },
        });

        const directory = files.directory[0..files.directory_length];
        const separator = std.Io.Dir.path.sep;

        return std.mem.print(target, "{s}{c}{s}", .{ directory, separator, file.name });
    }
};

test "a specification at the size limit is read and one byte more is refused" {
    const generator = try testing.allocator.create(Generator);
    defer testing.allocator.destroy(generator);

    const source = try testing.allocator.alloc(u8, source_bytes_max + 1);
    defer testing.allocator.free(source);

    var files: TestFiles = undefined;
    var path_buffer: [1100]u8 = undefined;

    try files.init();
    defer files.temporary.cleanup();

    @memset(source, ' ');
    source[0] = '#';

    source[source.len - 1] = '\n';

    const kept = try files.write(&.{ .data = source[1..], .name = "kept.yaml" }, &path_buffer);

    try testing.expectError(error.SchemaInvalid, generate(testing.io, generator, kept));

    const refused = try files.write(&.{ .data = source, .name = "refused.yaml" }, &path_buffer);

    try testing.expectError(error.SpecificationTooLarge, generate(testing.io, generator, refused));
}

test "an output file is current only when it matches the generated output byte for byte" {
    const generator = try testing.allocator.create(Generator);
    defer testing.allocator.destroy(generator);

    const content = try testing.allocator.alloc(u8, output_bytes_max + 1);
    defer testing.allocator.free(content);

    var files: TestFiles = undefined;
    var path_buffer: [1100]u8 = undefined;

    try files.init();
    defer files.temporary.cleanup();

    @memset(content, 'z');

    const generated = content[0..output_bytes_max];
    const path = try files.write(&.{ .data = generated, .name = "model.zig" }, &path_buffer);
    const output = Output{ .content = generated, .path = path };

    try testing.expect(output_current(testing.io, generator, &output));

    _ = try files.write(&.{ .data = content, .name = "model.zig" }, &path_buffer);

    try testing.expect(!output_current(testing.io, generator, &output));

    _ = try files.write(&.{ .data = generated[1..], .name = "model.zig" }, &path_buffer);

    try testing.expect(!output_current(testing.io, generator, &output));

    const missing = Output{ .content = generated, .path = "missing/model.zig" };

    try testing.expect(!output_current(testing.io, generator, &missing));
}
