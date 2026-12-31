const std = @import("std");

const schema_module = @import("schema.zig");

const assert = std.debug.assert;

const Expression = schema_module.Expression;
const Field = schema_module.Field;
const Operation = schema_module.Operation;
const Parameter = schema_module.Parameter;
const Schema = schema_module.Schema;
const Value = schema_module.Value;

pub const Error = std.Io.Writer.Error;

const column_count_max: u32 = 100;
const line_bytes_max: u32 = 16 * 1024;
const map_entry_indentation = "        ";

comptime {
    assert(line_bytes_max > column_count_max);
    assert(map_entry_indentation.len == 8);
}

const model_header =
    \\const json_module = @import("json");
    \\
    \\const Empty = json_module.Empty;
    \\const EntryType = json_module.EntryType;
    \\const Raw = json_module.Raw;
    \\
;

const api_header =
    \\const std = @import("std");
    \\
    \\const client_module = @import("client.zig");
    \\const json_module = @import("json");
    \\const model = @import("model.zig");
    \\const stream = @import("stream.zig");
    \\
    \\const assert = std.debug.assert;
    \\
    \\const ByteStream = stream.ByteStream;
    \\const Client = client_module.Client;
    \\const EntryType = json_module.EntryType;
    \\const Error = client_module.Error;
    \\const FrameStream = stream.FrameStream;
    \\const Hijack = stream.Hijack;
    \\const MessageStreamType = stream.MessageStreamType;
    \\const Raw = json_module.Raw;
    \\const Upload = client_module.Upload;
    \\const WebSocket = stream.WebSocket;
    \\
;

const Layout = enum {
    line,
    wrapped,
};

const Delimiters = struct {
    close: []const u8,
    open: []const u8,
    separator: []const u8,
};

const map_line: Delimiters = .{ .close = " };", .open = " = .{ ", .separator = ", " };
const signature_line: Delimiters = .{ .close = ") Error!", .open = "(", .separator = ", " };

const map_wrapped: Delimiters = .{
    .close = ",\n    };",
    .open = " = .{\n        ",
    .separator = ",\n        ",
};

const signature_wrapped: Delimiters = .{
    .close = ",\n) Error!",
    .open = "(\n    ",
    .separator = ",\n    ",
};

const Order = struct {
    indices: [schema_module.type_count_max]u32,

    fn types_sorted(order: *Order, schema: *const Schema) []const u32 {
        assert(schema.type_count > 0);
        assert(schema.type_count <= schema_module.type_count_max);

        const indices = order.indices[0..schema.type_count];

        for (indices, 0..) |*index, position| index.* = @intCast(position);

        std.sort.insertion(u32, indices, schema, type_less);

        return indices;
    }

    fn operations_sorted(order: *Order, schema: *const Schema) []const u32 {
        assert(schema.operation_count > 0);
        assert(schema.operation_count <= schema_module.operation_count_max);

        const indices = order.indices[0..schema.operation_count];

        for (indices, 0..) |*index, position| index.* = @intCast(position);

        std.sort.insertion(u32, indices, schema, operation_less);

        return indices;
    }
};

fn type_less(schema: *const Schema, left: u32, right: u32) bool {
    assert(left < schema.type_count);
    assert(right < schema.type_count);

    return std.mem.lessThan(u8, schema.types[left].name, schema.types[right].name);
}

fn operation_less(schema: *const Schema, left: u32, right: u32) bool {
    assert(left < schema.operation_count);
    assert(right < schema.operation_count);

    const left_name = schema.operations[left].function_name;
    const right_name = schema.operations[right].function_name;

    return std.mem.lessThan(u8, left_name, right_name);
}

pub const Emitter = struct {
    order: Order,
    schema: *const Schema,
    writer: *std.Io.Writer,

    pub fn model_write(emitter: *Emitter) Error!void {
        assert(emitter.schema.type_count > 0);
        assert(emitter.writer.buffer.len > 0);

        try emitter.writer.writeAll(model_header);

        for (emitter.order.types_sorted(emitter.schema)) |index| {
            try emitter.writer.writeAll("\n");

            switch (emitter.schema.types[index].kind) {
                .enumeration => try emitter.enumeration_write(index),
                .structure => try emitter.structure_write(index),
            }
        }
    }

    fn enumeration_write(emitter: *Emitter, index: u32) Error!void {
        assert(index < emitter.schema.type_count);
        assert(emitter.schema.types[index].kind == .enumeration);

        const writer = emitter.writer;
        const values = emitter.schema.values_of(index);

        try writer.print("pub const {s} = enum {{\n", .{emitter.schema.types[index].name});

        var unrecognized_written = false;

        for (values) |value| {
            if (!unrecognized_written) {
                if (std.mem.lessThan(u8, "unrecognized", value.name)) {
                    try writer.writeAll("    unrecognized,\n");

                    unrecognized_written = true;
                }
            }

            try writer.print("    {s},\n", .{value.name});
        }

        if (!unrecognized_written) try writer.writeAll("    unrecognized,\n");

        try writer.writeAll("\n");
        try map_write(Value, writer, "json", values);
        try writer.writeAll("};\n");
    }

    fn structure_write(emitter: *Emitter, index: u32) Error!void {
        assert(index < emitter.schema.type_count);
        assert(emitter.schema.types[index].kind == .structure);

        const writer = emitter.writer;
        const fields = emitter.schema.fields_of(index);

        try writer.print("pub const {s} = struct {{\n", .{emitter.schema.types[index].name});

        for (fields) |*field| {
            try writer.print("    {s}: ?", .{field.name});
            try emitter.expression_write(writer, field.expression, "");
            try writer.writeAll(" = null,\n");
        }

        if (fields.len == 0) {
            try writer.writeAll("    pub const json = .{};\n};\n");

            return;
        }

        try writer.writeAll("\n");
        try map_write(Field, writer, "json", fields);
        try writer.writeAll("};\n");
    }

    fn expression_write(
        emitter: *const Emitter,
        writer: *std.Io.Writer,
        expression: u32,
        prefix: []const u8,
    ) Error!void {
        assert(expression < emitter.schema.expression_count);
        assert(prefix.len < 16);

        var current = expression;
        var closing_count: u32 = 0;

        for (0..schema_module.chain_depth_max) |_| {
            switch (emitter.schema.expressions[current]) {
                .boolean => break try writer.writeAll("bool"),
                .empty => break try writer.writeAll("Empty"),
                .float => break try writer.writeAll("f64"),
                .integer => |integer| break try writer.writeAll(integer.type_name()),
                .map => |child| {
                    try writer.writeAll("[]const EntryType(");
                    closing_count += 1;
                    current = child;
                },
                .named => |index| {
                    break try writer.print("{s}{s}", .{ prefix, emitter.schema.types[index].name });
                },
                .optional => |child| {
                    try writer.writeAll("?");
                    current = child;
                },
                .raw => break try writer.writeAll("Raw"),
                .sequence => |child| {
                    try writer.writeAll("[]const ");
                    current = child;
                },
                .string => break try writer.writeAll("[]const u8"),
            }
        } else unreachable;

        try writer.splatByteAll(')', closing_count);
    }

    pub fn api_write(emitter: *Emitter) Error!void {
        assert(emitter.schema.operation_count > 0);
        assert(emitter.writer.buffer.len > 0);

        try emitter.writer.writeAll(api_header);

        const sorted = emitter.order.operations_sorted(emitter.schema);

        for (sorted) |index| {
            const operation = &emitter.schema.operations[index];
            if (operation.query_count == 0) continue;

            try emitter.writer.writeAll("\n");
            try emitter.query_write(operation);
        }

        for (sorted) |index| {
            try emitter.writer.writeAll("\n");
            try emitter.function_write(&emitter.schema.operations[index]);
        }
    }

    fn query_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.query_count > 0);
        assert(operation.query_type_name.len > 0);

        const writer = emitter.writer;
        const parameters = emitter.schema.parameters_of(operation);

        try writer.print("pub const {s} = struct {{\n", .{operation.query_type_name});

        for (parameters) |parameter| {
            try writer.print("    {s}: ", .{parameter.name});

            if (!parameter.required) try writer.writeAll("?");

            try emitter.expression_write(writer, parameter.expression, "model.");

            if (!parameter.required) try writer.writeAll(" = null");

            try writer.writeAll(",\n");
        }

        try writer.writeAll("\n");
        try map_write(Parameter, writer, "query", parameters);
        try writer.writeAll("};\n");
    }

    fn function_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.function_name.len > 0);
        assert(operation.path.len > 0);

        try emitter.signature_write(operation);
        try emitter.preconditions_write(operation);
        try emitter.request_write(operation);
        try emitter.response_write(operation);
        try emitter.writer.writeAll("}\n");
    }

    fn signature_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.function_name.len > 0);
        assert(operation.kind != .messages or operation.response != schema_module.none);

        var buffer: [line_bytes_max]u8 = undefined;
        var line: std.Io.Writer = .fixed(&buffer);

        try emitter.signature_render(&line, operation, .line);

        if (line.buffered().len <= column_count_max) {
            try emitter.writer.print("{s}\n", .{line.buffered()});

            return;
        }

        try emitter.signature_render(emitter.writer, operation, .wrapped);
        try emitter.writer.writeAll("\n");
    }

    fn signature_render(
        emitter: *const Emitter,
        writer: *std.Io.Writer,
        operation: *const Operation,
        layout: Layout,
    ) Error!void {
        assert(operation.function_name.len > 0);
        assert(writer.buffer.len > 0);

        const delimiters = switch (layout) {
            .line => &signature_line,
            .wrapped => &signature_wrapped,
        };

        try writer.print("pub fn {s}", .{operation.function_name});
        try writer.writeAll(delimiters.open);
        try writer.writeAll("client: *Client");

        if (operation.path_parameter.len > 0) {
            try writer.writeAll(delimiters.separator);
            try writer.print("{s}: []const u8", .{operation.path_parameter});
        }

        if (operation.query_count > 0) {
            try writer.writeAll(delimiters.separator);
            try writer.print("query: *const {s}", .{operation.query_type_name});
        }

        if (operation.authentication) {
            try writer.writeAll(delimiters.separator);
            try writer.writeAll("authentication: *const model.AuthConfig");
        }

        if (operation.registry_configuration) {
            try writer.writeAll(delimiters.separator);
            try writer.writeAll("registry_configuration: []const EntryType(model.AuthConfig)");
        }

        try emitter.body_parameter_write(writer, operation, delimiters);

        if (result_pointer_is(operation)) {
            try writer.writeAll(delimiters.separator);
            try writer.writeAll("result: *");
            try emitter.result_type_write(writer, operation);
        }

        try writer.writeAll(delimiters.close);
        try emitter.return_type_write(writer, operation);
        try writer.writeAll(" {");
    }

    fn body_parameter_write(
        emitter: *const Emitter,
        writer: *std.Io.Writer,
        operation: *const Operation,
        delimiters: *const Delimiters,
    ) Error!void {
        assert(operation.function_name.len > 0);
        assert(delimiters.separator.len > 0);

        switch (operation.body) {
            .json => |expression| {
                try writer.writeAll(delimiters.separator);
                try writer.writeAll("body: *const ");
                try emitter.expression_write(writer, expression, "model.");
            },
            .none => {},
            .upload => {
                try writer.writeAll(delimiters.separator);
                try writer.writeAll("upload: *const Upload");
            },
        }
    }

    fn result_type_write(
        emitter: *const Emitter,
        writer: *std.Io.Writer,
        operation: *const Operation,
    ) Error!void {
        assert(result_pointer_is(operation));
        assert(writer.buffer.len > 0);

        switch (operation.kind) {
            .json => try emitter.expression_write(writer, operation.response, "model."),
            .path_stat => try writer.writeAll("client_module.PathStat"),
            .ping => try writer.writeAll("client_module.Ping"),
            .bytes, .empty, .frames, .hijack, .messages, .websocket => unreachable,
        }
    }

    fn return_type_write(
        emitter: *const Emitter,
        writer: *std.Io.Writer,
        operation: *const Operation,
    ) Error!void {
        assert(operation.function_name.len > 0);
        assert(writer.buffer.len > 0);

        switch (operation.kind) {
            .bytes => try writer.writeAll("ByteStream"),
            .empty, .json, .path_stat, .ping => try writer.writeAll("void"),
            .frames => try writer.writeAll("FrameStream"),
            .hijack => try writer.writeAll("Hijack"),
            .messages => {
                try writer.writeAll("MessageStreamType(");
                try emitter.expression_write(writer, operation.response, "model.");
                try writer.writeAll(")");
            },
            .websocket => try writer.writeAll("WebSocket"),
        }
    }

    fn preconditions_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.function_name.len > 0);
        assert(emitter.writer.buffer.len > 0);

        const writer = emitter.writer;

        try writer.writeAll("    assert(client.phase == .idle);\n");

        if (operation.path_parameter.len > 0) {
            try writer.print("    assert({s}.len > 0);\n", .{operation.path_parameter});
        }

        if (operation.registry_configuration) {
            try writer.writeAll(
                "    assert(registry_configuration.len <= " ++
                    "client_module.registry_configuration_count_max);\n",
            );
        }

        try writer.writeAll("\n");
    }

    fn request_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.path.len > 0);
        assert(emitter.writer.buffer.len > 0);

        const writer = emitter.writer;

        if (operation.kind == .ping) {
            try writer.print("    try client.request_open_unversioned(.{t}, \"{s}\");\n", .{
                operation.method,
                operation.path,
            });
        } else {
            try writer.print("    try client.request_open(.{t}, \"{s}\", &.{{{s}}});\n", .{
                operation.method,
                operation.path,
                operation.path_parameter,
            });
        }

        if (operation.query_count > 0) {
            try writer.print("    try client.request_query({s}, query);\n", .{
                operation.query_type_name,
            });
        }

        if (operation.authentication) {
            try writer.writeAll("    try client.request_authentication(authentication);\n");
        }

        if (operation.registry_configuration) {
            try writer.writeAll(
                "    try client.request_registry_configuration(registry_configuration);\n",
            );
        }

        try emitter.request_upgrade_write(operation);
        try emitter.request_send_write(operation);
    }

    fn request_upgrade_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.path.len > 0);
        assert(emitter.writer.buffer.len > 0);

        switch (operation.upgrade) {
            .h2c => try emitter.writer.writeAll("    try client.request_upgrade(.h2c);\n"),
            .none => {},
            .tcp => try emitter.writer.writeAll("    try client.request_upgrade(.tcp);\n"),
        }

        if (operation.kind == .websocket) {
            try emitter.writer.writeAll("    try client.request_websocket();\n");
        }
    }

    fn request_send_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.path.len > 0);
        assert(emitter.writer.buffer.len > 0);

        const writer = emitter.writer;

        switch (operation.body) {
            .json => |expression| {
                try writer.writeAll("    try client.request_send_json(");
                try emitter.expression_write(writer, expression, "model.");
                try writer.writeAll(", body);\n");
            },
            .none => try writer.writeAll("    try client.request_send_empty();\n"),
            .upload => try writer.writeAll("    try client.request_send_upload(upload);\n"),
        }
    }

    fn response_write(emitter: *Emitter, operation: *const Operation) Error!void {
        assert(operation.path.len > 0);
        assert(emitter.writer.buffer.len > 0);

        const writer = emitter.writer;

        switch (operation.kind) {
            .bytes => try stream_return_write(writer, "response_bytes()", .streaming),
            .empty => try writer.writeAll(
                "\n    try client.response_empty();\n\n    assert(client.phase == .idle);\n",
            ),
            .frames => try stream_return_write(writer, "response_frames()", .streaming),
            .hijack => try stream_return_write(writer, "response_hijack()", .hijacked),
            .json => {
                try writer.writeAll("\n    try client.response_json(");
                try emitter.expression_write(writer, operation.response, "model.");
                try writer.writeAll(", result);\n\n    assert(client.phase == .idle);\n");
            },
            .messages => {
                try writer.writeAll("\n    const result = try client.response_messages(");
                try emitter.expression_write(writer, operation.response, "model.");
                try writer.writeAll(");\n\n    assert(client.phase == .streaming);\n\n");
                try writer.writeAll("    return result;\n");
            },
            .path_stat => try writer.writeAll(
                "\n    try client.response_path_stat(result);\n\n" ++
                    "    assert(client.phase == .idle);\n",
            ),
            .ping => try writer.writeAll(
                "\n    try client.response_ping(result);\n\n    assert(client.phase == .idle);\n",
            ),
            .websocket => try stream_return_write(writer, "response_websocket()", .hijacked),
        }
    }
};

fn map_write(
    comptime Item: type,
    writer: *std.Io.Writer,
    name: []const u8,
    items: []const Item,
) Error!void {
    comptime assert(@hasField(Item, "json_name"));
    assert(name.len > 0);
    assert(items.len > 0);

    var buffer: [line_bytes_max]u8 = undefined;
    var line: std.Io.Writer = .fixed(&buffer);

    try map_render(Item, &line, name, items, .line);

    if (line.buffered().len <= column_count_max) {
        try writer.print("{s}\n", .{line.buffered()});

        return;
    }

    try map_render(Item, writer, name, items, .wrapped);
    try writer.writeAll("\n");
}

fn map_render(
    comptime Item: type,
    writer: *std.Io.Writer,
    name: []const u8,
    items: []const Item,
    layout: Layout,
) Error!void {
    comptime assert(@hasField(Item, "json_name"));
    assert(name.len > 0);
    assert(items.len > 0);

    const delimiters = switch (layout) {
        .line => &map_line,
        .wrapped => &map_wrapped,
    };

    try writer.print("    pub const {s}", .{name});
    try writer.writeAll(delimiters.open);

    for (items, 0..) |*item, index| {
        if (index > 0) try writer.writeAll(delimiters.separator);

        try entry_write(Item, writer, item, layout);
    }

    try writer.writeAll(delimiters.close);
}

fn entry_write(
    comptime Item: type,
    writer: *std.Io.Writer,
    item: *const Item,
    layout: Layout,
) Error!void {
    comptime assert(@hasField(Item, "json_name"));
    assert(item.name.len > 0);

    if (Item == Parameter) return query_entry_write(writer, item, layout);

    try writer.print(".{s} = ", .{item.name});
    try string_literal_write(writer, item.json_name);
}

fn query_entry_write(
    writer: *std.Io.Writer,
    parameter: *const Parameter,
    layout: Layout,
) Error!void {
    assert(parameter.name.len > 0);
    assert(parameter.json_name.len > 0);

    if (layout == .line) return query_entry_line_write(writer, parameter);

    var buffer: [line_bytes_max]u8 = undefined;
    var line: std.Io.Writer = .fixed(&buffer);

    try query_entry_line_write(&line, parameter);

    if (map_entry_indentation.len + line.buffered().len + 1 <= column_count_max) {
        try writer.writeAll(line.buffered());

        return;
    }

    try writer.print(".{s} = .{{\n", .{parameter.name});
    try writer.print("            .format = .{t},\n            .name = ", .{parameter.format});
    try string_literal_write(writer, parameter.json_name);
    try writer.writeAll(",\n        }");
}

fn query_entry_line_write(writer: *std.Io.Writer, parameter: *const Parameter) Error!void {
    assert(parameter.name.len > 0);
    assert(parameter.json_name.len > 0);

    try writer.print(".{s} = .{{ .format = .{t}, .name = ", .{ parameter.name, parameter.format });
    try string_literal_write(writer, parameter.json_name);
    try writer.writeAll(" }");
}

const Phase = enum {
    hijacked,
    streaming,
};

fn stream_return_write(writer: *std.Io.Writer, call: []const u8, phase: Phase) Error!void {
    assert(call.len > 0);
    assert(writer.buffer.len > 0);

    try writer.print(
        "\n    const result = try client.{s};\n\n    assert(client.phase == .{t});\n\n" ++
            "    return result;\n",
        .{ call, phase },
    );
}

fn result_pointer_is(operation: *const Operation) bool {
    assert(operation.function_name.len > 0);

    return switch (operation.kind) {
        .json, .path_stat, .ping => true,
        .bytes, .empty, .frames, .hijack, .messages, .websocket => false,
    };
}

fn string_literal_write(writer: *std.Io.Writer, text: []const u8) Error!void {
    assert(text.len < 4096);
    assert(writer.buffer.len > 0);

    try writer.writeByte('"');

    for (text) |byte| {
        switch (byte) {
            '"' => try writer.writeAll("\\\""),
            '\\' => try writer.writeAll("\\\\"),
            0x20...0x21, 0x23...0x5b, 0x5d...0x7e => try writer.writeByte(byte),
            else => try writer.print("\\x{x:0>2}", .{byte}),
        }
    }

    try writer.writeByte('"');
}
