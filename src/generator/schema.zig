const std = @import("std");

const naming = @import("naming.zig");
const yaml = @import("yaml");

const assert = std.debug.assert;

const Document = yaml.Document;
const Entry = yaml.Entries.Entry;
const Node = yaml.Node;

pub const chain_depth_max: u32 = 16;
pub const expression_count_max: u32 = 16384;
pub const field_count_max: u32 = 8192;
pub const name_bytes_max: u32 = 1024 * 1024;
pub const none: u32 = std.math.maxInt(u32);
pub const operation_count_max: u32 = 160;
pub const parameter_count_max: u32 = 1024;
pub const source_count_max: u32 = 16;
pub const type_count_max: u32 = 1024;
pub const value_count_max: u32 = 2048;

comptime {
    assert(type_count_max < none);
    assert(field_count_max >= type_count_max);
}

pub const Error = error{
    ChainTooDeep,
    DefinitionMissing,
    ExpressionsExhausted,
    FieldNameCollision,
    FieldsExhausted,
    NamesExhausted,
    OperationsExhausted,
    ParameterInvalid,
    ParametersExhausted,
    ReferenceInvalid,
    SchemaInvalid,
    SourcesExhausted,
    TypeNameCollision,
    TypesExhausted,
    ValuesExhausted,
} || naming.Error;

pub const Integer = enum {
    signed_32,
    signed_64,
    unsigned_16,
    unsigned_32,
    unsigned_64,
    unsigned_8,

    pub fn type_name(integer: Integer) []const u8 {
        const result = switch (integer) {
            .signed_32 => "i32",
            .signed_64 => "i64",
            .unsigned_16 => "u16",
            .unsigned_32 => "u32",
            .unsigned_64 => "u64",
            .unsigned_8 => "u8",
        };

        assert(std.zig.primitives.isPrimitive(result));

        return result;
    }
};

pub const Expression = union(enum) {
    boolean,
    empty,
    float,
    integer: Integer,
    map: u32,
    named: u32,
    optional: u32,
    raw,
    sequence: u32,
    string,
};

pub const TypeKind = enum {
    enumeration,
    structure,
};

pub const Type = struct {
    definition: ?Node,
    field_count: u32,
    field_first: u32,
    kind: TypeKind,
    name: []const u8,
    schema: Node,
    value_count: u32,
    value_first: u32,
};

pub const Field = struct {
    expression: u32,
    json_name: []const u8,
    name: []const u8,
};

pub const Value = struct {
    json_name: []const u8,
    name: []const u8,
};

pub const Method = enum {
    delete,
    get,
    head,
    post,
    put,
};

pub const Kind = enum {
    bytes,
    empty,
    frames,
    hijack,
    json,
    messages,
    path_stat,
    ping,
    websocket,
};

pub const QueryFormat = enum {
    json,
    json_repeated,
    plain,
    repeated,
};

pub const Parameter = struct {
    expression: u32,
    format: QueryFormat,
    json_name: []const u8,
    name: []const u8,
    required: bool,
};

pub const Upgrade = enum {
    h2c,
    none,
    tcp,
};

pub const Body = union(enum) {
    json: u32,
    none,
    upload,
};

pub const Operation = struct {
    authentication: bool,
    body: Body,
    function_name: []const u8,
    kind: Kind,
    method: Method,
    path: []const u8,
    path_parameter: []const u8,
    query_count: u32,
    query_first: u32,
    query_type_name: []const u8,
    registry_configuration: bool,
    response: u32,
    upgrade: Upgrade,
};

const Context = struct {
    owner: []const u8,
    property: []const u8,
};

const Descent = struct {
    node: Node,
    wrapper: u32,
};

const KindSource = struct {
    identifier: []const u8,
    method: Method,
    node: Node,
    response: u32,
};

const Link = struct {
    child: u32,
    hole: u32,
};

const Member = struct {
    property: Entry,
    type_index: u32,
};

const QueryKey = struct {
    operation: []const u8,
    parameter: []const u8,
};

const TypeRequest = struct {
    definition: ?Node,
    kind: TypeKind,
    name: []const u8,
    schema: Node,
};

const SourceStack = struct {
    count: u32,
    items: [source_count_max]Node,

    fn push(stack: *SourceStack, item: Node) Error!void {
        assert(stack.count <= source_count_max);
        assert(@backingInt(item) != none);

        if (stack.count == source_count_max) return error.SourcesExhausted;

        stack.items[stack.count] = item;
        stack.count += 1;
    }

    fn pop(stack: *SourceStack) Node {
        assert(stack.count > 0);
        assert(stack.count <= source_count_max);

        stack.count -= 1;

        return stack.items[stack.count];
    }

    fn members_push(stack: *SourceStack, document: *const Document, members: Node) Error!void {
        assert(@backingInt(members) < document.node_count);
        assert(stack.count <= source_count_max);

        var reversed: [source_count_max]Node = undefined;
        var reversed_count: u32 = 0;
        var iterator = try items_of(document, members);

        for (0..source_count_max + 1) |_| {
            const item = iterator.next() orelse break;

            if (reversed_count == reversed.len) return error.SourcesExhausted;

            reversed[reversed_count] = item;
            reversed_count += 1;
        }

        for (0..reversed_count) |offset| try stack.push(reversed[reversed_count - 1 - offset]);
    }
};

const Inline = struct {
    owner: []const u8,
    parts: [chain_depth_max + 2][]const u8,
    part_count: u32,
};

const Step = union(enum) {
    alias: Node,
    enumeration: Node,
    leaf: Expression,
    map: Node,
    sequence: Node,
    structure: Node,
};

const ReferenceOverride = struct {
    definition: []const u8,
    owner: []const u8,
    property: []const u8,
};

const FieldOverride = struct {
    key: []const u8,
    name: []const u8,
    owner: []const u8,
};

const Augmentation = struct {
    expression: Expression,
    key: []const u8,
    owner: []const u8,
};

const QueryShape = enum {
    filters,
    platform,
    platform_list,
    raw,
    string_list,
    string_map,
    string_map_nullable,
};

const QueryEncoding = struct {
    format: QueryFormat,
    operation: []const u8,
    parameter: []const u8,
    shape: QueryShape,
};

const QueryName = struct {
    name: []const u8,
    operation: []const u8,
    parameter: []const u8,
};

const OperationName = struct {
    name: []const u8,
    operation: []const u8,
};

const MessageType = struct {
    definition: []const u8,
    operation: []const u8,
};

const TagPrefix = struct {
    owner: []const u8,
    prefix: []const u8,
};

const tag_prefixes = [_]TagPrefix{.{ .owner = "SystemInfoCgroupVersion", .prefix = "version" }};

const reference_overrides = [_]ReferenceOverride{
    .{ .definition = "BuildCache", .owner = "BuildCacheDiskUsage", .property = "Items" },
    .{ .definition = "ContainerSummary", .owner = "ContainersDiskUsage", .property = "Items" },
    .{ .definition = "ImageSummary", .owner = "ImagesDiskUsage", .property = "Items" },
    .{ .definition = "ServiceInfo", .owner = "NetworkInspect", .property = "Services" },
    .{ .definition = "Volume", .owner = "VolumesDiskUsage", .property = "Items" },
};

const field_overrides = [_]FieldOverride{
    .{ .key = "Error", .name = "error_detail", .owner = "ContainerWaitResponse" },
    .{ .key = "For", .name = "manifest_digest", .owner = "ImageManifestSummaryAttestationData" },
};

const augmentations = [_]Augmentation{
    .{ .expression = .string, .key = "auth", .owner = "AuthConfig" },
    .{ .expression = .string, .key = "email", .owner = "AuthConfig" },
    .{ .expression = .string, .key = "identitytoken", .owner = "AuthConfig" },
    .{ .expression = .string, .key = "registrytoken", .owner = "AuthConfig" },
    .{ .expression = .raw, .key = "aux", .owner = "PushImageInfo" },
};

const query_encodings = [_]QueryEncoding{
    .{ .format = .json, .operation = "", .parameter = "filters", .shape = .filters },
    .{
        .format = .json,
        .operation = "ImageBuild",
        .parameter = "buildargs",
        .shape = .string_map_nullable,
    },
    .{
        .format = .json,
        .operation = "ImageBuild",
        .parameter = "cachefrom",
        .shape = .string_list,
    },
    .{ .format = .json, .operation = "ImageBuild", .parameter = "labels", .shape = .string_map },
    .{ .format = .json, .operation = "ImageBuild", .parameter = "outputs", .shape = .raw },
    .{ .format = .json, .operation = "ImageHistory", .parameter = "platform", .shape = .platform },
    .{ .format = .json, .operation = "ImageInspect", .parameter = "platform", .shape = .platform },
    .{ .format = .json, .operation = "ImagePush", .parameter = "platform", .shape = .platform },
    .{
        .format = .json_repeated,
        .operation = "ImageAttestations",
        .parameter = "platform",
        .shape = .platform_list,
    },
    .{
        .format = .json_repeated,
        .operation = "ImageDelete",
        .parameter = "platforms",
        .shape = .platform_list,
    },
    .{
        .format = .json_repeated,
        .operation = "ImageGet",
        .parameter = "platform",
        .shape = .platform_list,
    },
    .{
        .format = .json_repeated,
        .operation = "ImageGetAll",
        .parameter = "platform",
        .shape = .platform_list,
    },
    .{
        .format = .json_repeated,
        .operation = "ImageLoad",
        .parameter = "platform",
        .shape = .platform_list,
    },
};

const query_names = [_]QueryName{
    .{ .name = "build_arguments", .operation = "", .parameter = "buildargs" },
    .{ .name = "cache_from", .operation = "", .parameter = "cachefrom" },
    .{ .name = "copy_uid_gid", .operation = "", .parameter = "copyUIDGID" },
    .{ .name = "cpu_period", .operation = "", .parameter = "cpuperiod" },
    .{ .name = "cpu_quota", .operation = "", .parameter = "cpuquota" },
    .{ .name = "cpu_shares", .operation = "", .parameter = "cpushares" },
    .{ .name = "cpuset_cpus", .operation = "", .parameter = "cpusetcpus" },
    .{ .name = "extra_hosts", .operation = "", .parameter = "extrahosts" },
    .{ .name = "force_remove", .operation = "", .parameter = "forcerm" },
    .{ .name = "height", .operation = "", .parameter = "h" },
    .{ .name = "memory_swap", .operation = "", .parameter = "memswap" },
    .{ .name = "network_mode", .operation = "", .parameter = "networkmode" },
    .{ .name = "no_cache", .operation = "", .parameter = "nocache" },
    .{ .name = "no_prune", .operation = "", .parameter = "noprune" },
    .{ .name = "object_types", .operation = "SystemDataUsage", .parameter = "type" },
    .{ .name = "predicate_types", .operation = "ImageAttestations", .parameter = "type" },
    .{ .name = "quiet", .operation = "", .parameter = "q" },
    .{ .name = "remove", .operation = "", .parameter = "rm" },
    .{ .name = "shared_memory_size", .operation = "", .parameter = "shmsize" },
    .{ .name = "tag", .operation = "ImageBuild", .parameter = "t" },
    .{ .name = "timeout", .operation = "", .parameter = "t" },
    .{ .name = "volumes", .operation = "", .parameter = "v" },
    .{ .name = "width", .operation = "", .parameter = "w" },
};

const operation_names = [_]OperationName{
    .{ .name = "container_archive_put", .operation = "PutContainerArchive" },
    .{ .name = "execution_create", .operation = "ContainerExec" },
    .{ .name = "plugin_privileges_get", .operation = "GetPluginPrivileges" },
    .{ .name = "swarm_initialize", .operation = "SwarmInit" },
    .{ .name = "swarm_unlock_key", .operation = "SwarmUnlockkey" },
};

const message_types = [_]MessageType{
    .{ .definition = "BuildInfo", .operation = "ImageBuild" },
    .{ .definition = "BuildInfo", .operation = "ImageLoad" },
    .{ .definition = "ContainerStatsResponse", .operation = "ContainerStats" },
    .{ .definition = "CreateImageInfo", .operation = "ImageCreate" },
    .{ .definition = "CreateImageInfo", .operation = "PluginPull" },
    .{ .definition = "CreateImageInfo", .operation = "PluginUpgrade" },
    .{ .definition = "EventMessage", .operation = "SystemEvents" },
    .{ .definition = "PushImageInfo", .operation = "ImagePush" },
    .{ .definition = "PushImageInfo", .operation = "PluginPush" },
};

pub const Schema = struct {
    document: *const Document,
    error_context: [2][]const u8,
    expression_count: u32,
    expressions: [expression_count_max]Expression,
    field_count: u32,
    fields: [field_count_max]Field,
    name_used: u32,
    names: [name_bytes_max]u8,
    operation_count: u32,
    operations: [operation_count_max]Operation,
    parameter_count: u32,
    parameters: [parameter_count_max]Parameter,
    queue: [type_count_max]u32,
    queue_head: u32,
    queue_tail: u32,
    type_count: u32,
    types: [type_count_max]Type,
    value_count: u32,
    values: [value_count_max]Value,

    pub fn build(schema: *Schema, document: *const Document) Error!void {
        assert(schema.names.len == name_bytes_max);

        if (document.root_count() != 1) return error.SchemaInvalid;

        schema.document = document;
        schema.error_context = .{ "", "" };
        schema.expression_count = 0;
        schema.field_count = 0;
        schema.name_used = 0;
        schema.operation_count = 0;
        schema.parameter_count = 0;
        schema.queue_head = 0;
        schema.queue_tail = 0;
        schema.type_count = 0;
        schema.value_count = 0;

        const definitions = document.member(document.root(0), "definitions") orelse {
            return error.SchemaInvalid;
        };

        if (document.kind_of(definitions) != .mapping) return error.SchemaInvalid;

        try schema.definitions_declare(definitions);
        try schema.operations_declare();

        if (schema.operation_count == 0) return error.SchemaInvalid;

        try schema.queue_drain();
        try schema.augment();

        schema.members_sort();

        assert(schema.queue_head == schema.queue_tail);
        assert(schema.type_count > 0);
    }

    fn members_sort(schema: *Schema) void {
        assert(schema.type_count > 0);
        assert(schema.operation_count > 0);

        for (schema.types[0..schema.type_count]) |*model| {
            switch (model.kind) {
                .enumeration => std.sort.insertion(
                    Value,
                    schema.values[model.value_first..][0..model.value_count],
                    {},
                    value_less,
                ),
                .structure => std.sort.insertion(
                    Field,
                    schema.fields[model.field_first..][0..model.field_count],
                    {},
                    field_less,
                ),
            }
        }

        for (schema.operations[0..schema.operation_count]) |*operation| {
            std.sort.insertion(
                Parameter,
                schema.parameters[operation.query_first..][0..operation.query_count],
                {},
                parameter_less,
            );
        }
    }

    pub fn type_of(schema: *const Schema, index: u32) *const Type {
        assert(index < schema.type_count);
        assert(schema.type_count <= type_count_max);

        return &schema.types[index];
    }

    pub fn fields_of(schema: *const Schema, index: u32) []const Field {
        assert(index < schema.type_count);
        assert(schema.types[index].kind == .structure);

        const model = &schema.types[index];
        return schema.fields[model.field_first..][0..model.field_count];
    }

    pub fn values_of(schema: *const Schema, index: u32) []const Value {
        assert(index < schema.type_count);
        assert(schema.types[index].kind == .enumeration);

        const model = &schema.types[index];
        return schema.values[model.value_first..][0..model.value_count];
    }

    pub fn parameters_of(schema: *const Schema, operation: *const Operation) []const Parameter {
        assert(operation.query_first <= schema.parameter_count);
        assert(operation.query_count <= parameter_count_max);

        return schema.parameters[operation.query_first..][0..operation.query_count];
    }

    fn definitions_declare(schema: *Schema, definitions: Node) Error!void {
        assert(schema.type_count == 0);
        assert(schema.document.kind_of(definitions) == .mapping);

        const document = schema.document;
        var iterator = document.entries(definitions);

        for (0..document.count_of(definitions)) |_| {
            const entry = iterator.next() orelse break;
            const node = entry.value;
            const key = try key_text(document, entry);

            schema.error_context = .{ key, "" };

            switch (try schema.step_of(node, &.{ .owner = key, .property = "" })) {
                .alias => {},
                .enumeration => _ = try schema.type_declare(node, .enumeration, key),
                .leaf, .map, .sequence => {},
                .structure => _ = try schema.type_declare(node, .structure, key),
            }
        }
    }

    fn type_declare(schema: *Schema, node: Node, kind: TypeKind, raw_name: []const u8) Error!u32 {
        assert(schema.document.kind_of(node) == .mapping);
        assert(raw_name.len > 0);

        var writer = schema.name_writer();

        try naming.type_name_write(&writer, &.{raw_name});

        const name = schema.name_commit(&writer);

        return schema.type_add(
            &.{ .definition = node, .kind = kind, .name = name, .schema = node },
        );
    }

    fn type_add(schema: *Schema, request: *const TypeRequest) Error!u32 {
        assert(request.name.len > 0);
        assert(schema.document.kind_of(request.schema) == .mapping);

        if (schema.type_named(request.name) != null) return error.TypeNameCollision;
        if (schema.type_count == type_count_max) return error.TypesExhausted;

        const index = schema.type_count;

        schema.types[index] = .{
            .definition = request.definition,
            .field_count = 0,
            .field_first = 0,
            .kind = request.kind,
            .name = request.name,
            .schema = request.schema,
            .value_count = 0,
            .value_first = 0,
        };

        schema.type_count += 1;

        switch (request.kind) {
            .enumeration => try schema.enumeration_fill(index),
            .structure => {
                schema.queue[schema.queue_tail] = index;
                schema.queue_tail += 1;
            },
        }

        return index;
    }

    pub fn type_named(schema: *const Schema, name: []const u8) ?u32 {
        assert(name.len > 0);
        assert(schema.type_count <= type_count_max);

        for (schema.types[0..schema.type_count], 0..) |*model, index| {
            if (std.mem.eql(u8, model.name, name)) {
                const result: u32 = @intCast(index);

                assert(result < schema.type_count);

                return result;
            }
        }

        return null;
    }

    fn type_of_definition(schema: *const Schema, definition: Node) ?u32 {
        assert(@backingInt(definition) < schema.document.node_count);
        assert(schema.type_count <= type_count_max);

        for (schema.types[0..schema.type_count], 0..) |*model, index| {
            if (model.definition == definition) {
                const result: u32 = @intCast(index);

                assert(result < schema.type_count);

                return result;
            }
        }

        return null;
    }

    fn definition_of(schema: *const Schema, name: []const u8) Error!Node {
        assert(name.len > 0);
        assert(schema.document.root_count() == 1);

        const document = schema.document;
        const definition = document.path_find(document.root(0), &.{ "definitions", name });

        return definition orelse error.DefinitionMissing;
    }

    fn reference_resolve(schema: *const Schema, reference: []const u8) Error!Node {
        assert(reference.len <= yaml.limits.source_bytes_max);
        assert(schema.document.root_count() == 1);

        const prefix = "#/definitions/";
        if (!std.mem.startsWith(u8, reference, prefix)) return error.ReferenceInvalid;
        if (reference.len == prefix.len) return error.ReferenceInvalid;
        return schema.definition_of(reference[prefix.len..]);
    }

    fn enumeration_fill(schema: *Schema, index: u32) Error!void {
        assert(index < schema.type_count);
        assert(schema.types[index].kind == .enumeration);

        const document = schema.document;

        const values = document.member(schema.types[index].schema, "enum") orelse {
            return error.SchemaInvalid;
        };

        var iterator = try items_of(document, values);

        if (document.count_of(values) == 0) return error.SchemaInvalid;

        schema.types[index].value_first = schema.value_count;

        for (0..document.count_of(values)) |_| {
            const node = iterator.next() orelse break;
            const json_name = try scalar_text(document, node);
            var writer = schema.name_writer();

            try naming.tag_name_write(&writer, &.{
                .prefix = tag_prefix_of(schema.types[index].name),
                .value = json_name,
            });

            const name = schema.name_commit(&writer);

            try schema.value_add(index, &.{ .json_name = json_name, .name = name });
        }

        assert(schema.types[index].value_count > 0);
    }

    fn value_add(schema: *Schema, index: u32, value: *const Value) Error!void {
        assert(index < schema.type_count);
        assert(value.name.len > 0);

        const model = &schema.types[index];

        for (schema.values[model.value_first..schema.value_count]) |existing| {
            if (std.mem.eql(u8, existing.name, value.name)) return error.FieldNameCollision;
        }

        if (std.mem.eql(u8, value.name, "unrecognized")) return error.FieldNameCollision;
        if (schema.value_count == value_count_max) return error.ValuesExhausted;

        schema.values[schema.value_count] = value.*;
        schema.value_count += 1;
        model.value_count += 1;

        assert(model.value_first + model.value_count == schema.value_count);
    }

    fn queue_drain(schema: *Schema) Error!void {
        assert(schema.queue_head <= schema.queue_tail);
        assert(schema.queue_tail <= type_count_max);

        for (0..type_count_max) |_| {
            if (schema.queue_head == schema.queue_tail) return;

            const index = schema.queue[schema.queue_head];

            schema.queue_head += 1;
            schema.error_context = .{ schema.types[index].name, "" };

            try schema.structure_fill(index);
        }

        unreachable;
    }

    fn structure_fill(schema: *Schema, index: u32) Error!void {
        assert(index < schema.type_count);
        assert(schema.types[index].kind == .structure);

        var sources: [source_count_max]Node = undefined;
        const source_count = try schema.sources_collect(schema.types[index].schema, &sources);
        const document = schema.document;

        schema.types[index].field_first = schema.field_count;

        for (sources[0..source_count]) |properties| {
            var iterator = try entries_of(document, properties);

            for (0..document.count_of(properties)) |_| {
                const property = iterator.next() orelse break;

                try schema.field_declare(.{ .property = property, .type_index = index });
            }
        }
    }

    fn sources_collect(schema: *const Schema, root_node: Node, sources: []Node) Error!u32 {
        assert(schema.document.kind_of(root_node) == .mapping);
        assert(sources.len == source_count_max);

        const document = schema.document;
        var stack = SourceStack{ .count = 0, .items = undefined };
        var count: u32 = 0;

        try stack.push(root_node);

        for (0..source_count_max * 4) |_| {
            if (stack.count == 0) return count;

            const node = try schema.reference_follow(stack.pop());

            if (document.member(node, "allOf")) |members| try stack.members_push(document, members);

            if (document.member(node, "properties")) |properties| {
                if (count == sources.len) return error.SourcesExhausted;

                sources[count] = properties;
                count += 1;
            }
        }

        return error.SourcesExhausted;
    }

    fn reference_follow(schema: *const Schema, node: Node) Error!Node {
        assert(@backingInt(node) < schema.document.node_count);

        const reference = member_text(schema.document, node, "$ref") orelse return node;
        const result = try schema.reference_resolve(reference);

        assert(@backingInt(result) < schema.document.node_count);

        return result;
    }

    fn field_declare(schema: *Schema, member: Member) Error!void {
        assert(member.type_index < schema.type_count);
        assert(schema.types[member.type_index].kind == .structure);

        const index = member.type_index;

        const context = Context{
            .owner = schema.types[index].name,
            .property = try key_text(schema.document, member.property),
        };

        const name = try schema.field_name(&context);
        const model = &schema.types[index];

        schema.error_context = .{ context.owner, context.property };

        for (schema.fields[model.field_first..schema.field_count]) |*existing| {
            if (std.mem.eql(u8, existing.json_name, context.property)) {
                existing.expression = try schema.expression_of(member.property.value, &context);

                return;
            }

            if (std.mem.eql(u8, existing.name, name)) return error.FieldNameCollision;
        }

        const expression = try schema.expression_of(member.property.value, &context);

        try schema.field_add(index, &.{
            .expression = expression,
            .json_name = context.property,
            .name = name,
        });
    }

    fn field_add(schema: *Schema, index: u32, field: *const Field) Error!void {
        assert(index < schema.type_count);
        assert(field.expression < schema.expression_count);

        if (schema.field_count == field_count_max) return error.FieldsExhausted;

        const model = &schema.types[index];

        assert(model.field_first + model.field_count == schema.field_count);

        schema.fields[schema.field_count] = field.*;
        schema.field_count += 1;
        model.field_count += 1;
    }

    fn field_name(schema: *Schema, context: *const Context) Error![]const u8 {
        assert(context.owner.len > 0);
        assert(context.property.len > 0);

        for (field_overrides) |override| {
            if (std.mem.eql(u8, override.owner, context.owner)) {
                if (std.mem.eql(u8, override.key, context.property)) return override.name;
            }
        }

        var writer = schema.name_writer();

        try naming.field_name_write(&writer, context.property);

        const result = schema.name_commit(&writer);
        if (std.mem.eql(u8, result, "json")) return error.FieldNameCollision;
        return result;
    }

    fn augment(schema: *Schema) Error!void {
        assert(schema.type_count > 0);
        assert(schema.queue_head == schema.queue_tail);

        for (augmentations) |augmentation| {
            const index = schema.type_named(augmentation.owner) orelse {
                return error.DefinitionMissing;
            };

            const model = &schema.types[index];

            assert(model.kind == .structure);

            if (model.field_first + model.field_count != schema.field_count) {
                try schema.fields_move_last(index);
            }

            const expression = try schema.expression_add(augmentation.expression);

            const name = try schema.field_name(&.{
                .owner = augmentation.owner,
                .property = augmentation.key,
            });

            try schema.field_add(index, &.{
                .expression = expression,
                .json_name = augmentation.key,
                .name = name,
            });
        }
    }

    fn fields_move_last(schema: *Schema, index: u32) Error!void {
        assert(index < schema.type_count);
        assert(schema.types[index].kind == .structure);

        const model = &schema.types[index];
        if (model.field_count > field_count_max - schema.field_count) return error.FieldsExhausted;

        const first = schema.field_count;

        for (0..model.field_count) |offset| {
            schema.fields[first + offset] = schema.fields[model.field_first + offset];
        }

        model.field_first = first;
        schema.field_count += model.field_count;

        assert(model.field_first + model.field_count == schema.field_count);
    }

    fn name_writer(schema: *Schema) std.Io.Writer {
        assert(schema.name_used <= name_bytes_max);
        assert(schema.names.len == name_bytes_max);

        return .fixed(schema.names[schema.name_used..]);
    }

    fn name_commit(schema: *Schema, writer: *const std.Io.Writer) []const u8 {
        assert(writer.end > 0);
        assert(schema.name_used + writer.end <= name_bytes_max);

        const result = schema.names[schema.name_used..][0..writer.end];

        schema.name_used += @intCast(writer.end);

        return result;
    }

    fn name_join(schema: *Schema, parts: []const []const u8) Error![]const u8 {
        assert(parts.len > 0);
        assert(parts.len <= chain_depth_max + 2);

        var writer = schema.name_writer();

        try naming.type_name_write(&writer, parts);

        return schema.name_commit(&writer);
    }

    fn expression_add(schema: *Schema, expression: Expression) Error!u32 {
        assert(schema.expression_count <= expression_count_max);

        if (expression == .named) assert(expression.named < schema.type_count);

        if (schema.expression_count == expression_count_max) return error.ExpressionsExhausted;

        const index = schema.expression_count;

        schema.expressions[index] = expression;
        schema.expression_count += 1;

        return index;
    }

    fn expression_link(schema: *Schema, link: Link) void {
        assert(link.hole < link.child);
        assert(link.child < schema.expression_count);

        const slot = &schema.expressions[link.hole];

        switch (slot.*) {
            .map => slot.* = .{ .map = link.child },
            .optional => slot.* = .{ .optional = link.child },
            .sequence => slot.* = .{ .sequence = link.child },
            .boolean, .empty, .float, .integer, .named, .raw, .string => unreachable,
        }
    }

    pub fn expression_of(schema: *Schema, node: Node, context: *const Context) Error!u32 {
        assert(@backingInt(node) < schema.document.node_count);
        assert(context.owner.len > 0);

        var current = node;
        var hole: u32 = none;
        var head: u32 = none;
        var naming_inline = Inline{ .owner = context.owner, .parts = undefined, .part_count = 0 };

        naming_inline.parts[0] = context.owner;
        naming_inline.parts[1] = context.property;
        naming_inline.part_count = 2;

        for (0..chain_depth_max) |_| {
            const step = try schema.step_of(current, context);

            if (step == .alias) {
                current = step.alias;

                continue;
            }

            const created = try schema.step_expression(step, &naming_inline);

            if (head == none) head = created;
            if (hole != none) schema.expression_link(.{ .child = created, .hole = hole });

            switch (step) {
                .alias => unreachable,
                .enumeration, .leaf, .structure => return head,
                .map, .sequence => |next| {
                    hole = try schema.wrapper_descend(.{ .node = next, .wrapper = created });
                    current = next;
                    naming_inline.parts[naming_inline.part_count] = suffix_of(step);
                    naming_inline.part_count += 1;
                },
            }
        }

        return error.ChainTooDeep;
    }

    fn wrapper_descend(schema: *Schema, descent: Descent) Error!u32 {
        assert(descent.wrapper < schema.expression_count);

        const wrapper = schema.expressions[descent.wrapper];

        assert(wrapper == .map or wrapper == .sequence);

        if (!member_true(schema.document, descent.node, "x-nullable")) return descent.wrapper;

        const optional = try schema.expression_add(.{ .optional = none });

        schema.expression_link(.{ .child = optional, .hole = descent.wrapper });

        return optional;
    }

    fn step_of(schema: *Schema, node: Node, context: *const Context) Error!Step {
        assert(@backingInt(node) < schema.document.node_count);
        assert(context.owner.len > 0);

        const document = schema.document;

        if (member_text(document, node, "$ref")) |reference| {
            const definition = try schema.reference_resolve(reference);

            if (schema.type_of_definition(definition)) |index| {
                return .{ .leaf = .{ .named = index } };
            }

            return .{ .alias = definition };
        }

        if (document.member(node, "allOf")) |members| {
            if (document.kind_of(members) != .sequence) return error.SchemaInvalid;
            if (reference_only(document, node)) |reference| return .{ .alias = reference };
            return .{ .structure = node };
        }

        const kind = member_text(document, node, "type") orelse {
            return schema.step_untyped(node, context);
        };

        if (std.mem.eql(u8, kind, "object")) return step_object(document, node);

        if (std.mem.eql(u8, kind, "array")) {
            const items = document.member(node, "items") orelse return .{ .leaf = .raw };
            return .{ .sequence = items };
        }

        if (std.mem.eql(u8, kind, "string")) {
            if (document.member(node, "enum") != null) return .{ .enumeration = node };
            return .{ .leaf = .string };
        }

        if (std.mem.eql(u8, kind, "integer")) {
            const integer = try integer_of(member_text(document, node, "format"));
            return .{ .leaf = .{ .integer = integer } };
        }

        if (std.mem.eql(u8, kind, "number")) return .{ .leaf = .float };
        if (std.mem.eql(u8, kind, "boolean")) return .{ .leaf = .boolean };
        return error.SchemaInvalid;
    }

    fn step_untyped(schema: *Schema, node: Node, context: *const Context) Error!Step {
        assert(member_text(schema.document, node, "type") == null);
        assert(context.owner.len > 0);

        const document = schema.document;
        if (document.member(node, "properties") != null) return .{ .structure = node };
        if (document.member(node, "x-go-type") == null) return .{ .leaf = .raw };

        for (reference_overrides) |override| {
            if (!std.mem.eql(u8, override.owner, context.owner)) continue;
            if (!std.mem.eql(u8, override.property, context.property)) continue;

            const definition = try schema.definition_of(override.definition);

            const index = schema.type_of_definition(definition) orelse {
                return error.DefinitionMissing;
            };

            return .{ .leaf = .{ .named = index } };
        }

        return error.ReferenceInvalid;
    }

    fn step_expression(schema: *Schema, step: Step, naming_inline: *const Inline) Error!u32 {
        assert(step != .alias);
        assert(naming_inline.part_count >= 2);

        switch (step) {
            .alias => unreachable,
            .enumeration => |node| {
                const index = try schema.inline_declare(naming_inline, node, .enumeration);
                return schema.expression_add(.{ .named = index });
            },
            .leaf => |leaf| return schema.expression_add(leaf),
            .map => return schema.expression_add(.{ .map = none }),
            .sequence => return schema.expression_add(.{ .sequence = none }),
            .structure => |node| {
                const index = try schema.inline_declare(naming_inline, node, .structure);
                return schema.expression_add(.{ .named = index });
            },
        }
    }

    fn inline_declare(
        schema: *Schema,
        naming_inline: *const Inline,
        node: Node,
        kind: TypeKind,
    ) Error!u32 {
        assert(naming_inline.part_count >= 2);
        assert(schema.document.kind_of(node) == .mapping);

        const title = member_text(schema.document, node, "title");
        const parts = naming_inline.parts[0..naming_inline.part_count];

        const name = if (title) |text|
            try schema.name_join(&.{text})
        else
            try schema.name_join(parts_present(parts));

        return schema.type_add(
            &.{ .definition = null, .kind = kind, .name = name, .schema = node },
        );
    }

    fn operations_declare(schema: *Schema) Error!void {
        assert(schema.operation_count == 0);
        assert(schema.document.root_count() == 1);

        const document = schema.document;
        const paths = document.member(document.root(0), "paths") orelse return error.SchemaInvalid;
        var routes = try entries_of(document, paths);

        for (0..document.count_of(paths)) |_| {
            const route = routes.next() orelse break;
            const path = try key_text(document, route);
            var methods = try entries_of(document, route.value);

            for (0..document.count_of(route.value)) |_| {
                const method = methods.next() orelse break;

                try schema.operation_declare(path, method);
            }
        }
    }

    fn operation_declare(schema: *Schema, path: []const u8, method: Entry) Error!void {
        assert(path.len > 0);
        assert(@backingInt(method.value) < schema.document.node_count);

        const document = schema.document;
        const node = method.value;

        const identifier = member_text(document, node, "operationId") orelse {
            return error.SchemaInvalid;
        };

        if (identifier.len == 0) return error.SchemaInvalid;
        if (schema.operation_count == operation_count_max) return error.OperationsExhausted;

        schema.error_context = .{ identifier, "" };

        const operation = &schema.operations[schema.operation_count];
        const function_name = try schema.function_name_of(identifier);
        const pascal = try schema.name_join(&.{function_name});

        operation.* = .{
            .authentication = false,
            .body = .none,
            .function_name = function_name,
            .kind = .empty,
            .method = try method_of(try key_text(document, method)),
            .path = path,
            .path_parameter = "",
            .query_count = 0,
            .query_first = schema.parameter_count,
            .query_type_name = try schema.name_join(&.{ pascal, "Query" }),
            .registry_configuration = false,
            .response = none,
            .upgrade = .none,
        };

        schema.operation_count += 1;

        try schema.parameters_declare(operation, identifier, node);

        operation.response = try schema.response_of(pascal, node);

        operation.kind = try kind_of(document, &.{
            .identifier = identifier,
            .method = operation.method,
            .node = node,
            .response = operation.response,
        });

        operation.upgrade = upgrade_of(identifier, operation.kind);

        if (operation.kind == .messages) operation.response = try schema.message_of(identifier);
    }

    fn function_name_of(schema: *Schema, identifier: []const u8) Error![]const u8 {
        assert(identifier.len > 0);
        assert(schema.name_used <= name_bytes_max);

        for (operation_names) |override| {
            if (std.mem.eql(u8, override.operation, identifier)) return override.name;
        }

        var writer = schema.name_writer();

        try naming.snake_write(&writer, identifier);

        return schema.name_commit(&writer);
    }

    fn parameters_declare(
        schema: *Schema,
        operation: *Operation,
        identifier: []const u8,
        node: Node,
    ) Error!void {
        assert(identifier.len > 0);
        assert(schema.document.kind_of(node) == .mapping);

        const document = schema.document;
        const parameters = document.member(node, "parameters") orelse return;
        var iterator = try items_of(document, parameters);

        for (0..document.count_of(parameters)) |_| {
            const parameter = iterator.next() orelse break;

            const location = member_text(document, parameter, "in") orelse {
                return error.ParameterInvalid;
            };

            const name = member_text(document, parameter, "name") orelse {
                return error.ParameterInvalid;
            };

            if (location.len == 0) return error.ParameterInvalid;
            if (name.len == 0) return error.ParameterInvalid;

            schema.error_context = .{ identifier, name };

            if (std.mem.eql(u8, location, "path")) {
                operation.path_parameter = name;
            } else if (std.mem.eql(u8, location, "query")) {
                try schema.query_declare(operation, identifier, parameter);
            } else {
                try schema.parameter_other_declare(operation, location, parameter);
            }
        }
    }

    fn parameter_other_declare(
        schema: *Schema,
        operation: *Operation,
        location: []const u8,
        node: Node,
    ) Error!void {
        assert(location.len > 0);
        assert(schema.document.kind_of(node) == .mapping);

        const document = schema.document;
        const name = member_text(document, node, "name").?;

        if (std.mem.eql(u8, location, "body")) {
            const body = document.member(node, "schema") orelse return error.ParameterInvalid;
            const body_type = member_text(document, body, "type") orelse "";

            if (std.mem.eql(u8, body_type, "string")) {
                operation.body = .upload;

                return;
            }

            const pascal = try schema.name_join(&.{operation.function_name});
            const context = Context{ .owner = pascal, .property = "Body" };
            const expression = try schema.expression_of(body, &context);

            operation.body = .{ .json = expression };

            return;
        }

        if (!std.mem.eql(u8, location, "header")) return error.ParameterInvalid;

        if (std.ascii.eqlIgnoreCase(name, "X-Registry-Auth")) {
            operation.authentication = true;
        } else if (std.ascii.eqlIgnoreCase(name, "X-Registry-Config")) {
            operation.registry_configuration = true;
        } else {
            if (!std.ascii.eqlIgnoreCase(name, "Content-type")) return error.ParameterInvalid;
        }
    }

    fn query_declare(
        schema: *Schema,
        operation: *Operation,
        identifier: []const u8,
        node: Node,
    ) Error!void {
        assert(identifier.len > 0);
        assert(schema.document.kind_of(node) == .mapping);

        if (schema.parameter_count == parameter_count_max) return error.ParametersExhausted;

        const document = schema.document;
        const json_name = member_text(document, node, "name").?;
        const key = QueryKey{ .operation = identifier, .parameter = json_name };
        const name = try schema.query_name(&key);
        var format: QueryFormat = .plain;
        var expression: u32 = none;

        if (query_encoding_of(&key)) |encoding| {
            format = encoding.format;
            expression = try schema.query_shape_expression(encoding.shape);
        } else {
            const kind = member_text(document, node, "type") orelse return error.ParameterInvalid;

            if (std.mem.eql(u8, kind, "array")) {
                const collection = member_text(document, node, "collectionFormat") orelse "";
                if (!std.mem.eql(u8, collection, "multi")) return error.ParameterInvalid;

                format = .repeated;
                expression = try schema.expression_chain(&.{ .{ .sequence = none }, .string });
            } else {
                expression = try schema.expression_add(try scalar_of(document, node, kind));
            }
        }

        schema.parameters[schema.parameter_count] = .{
            .expression = expression,
            .format = format,
            .json_name = json_name,
            .name = name,
            .required = member_true(document, node, "required"),
        };

        schema.parameter_count += 1;
        operation.query_count += 1;

        assert(operation.query_first + operation.query_count == schema.parameter_count);
    }

    fn query_name(schema: *Schema, key: *const QueryKey) Error![]const u8 {
        assert(key.operation.len > 0);
        assert(key.parameter.len > 0);

        for (query_names) |override| {
            if (!std.mem.eql(u8, override.parameter, key.parameter)) continue;
            if (override.operation.len == 0) return override.name;
            if (std.mem.eql(u8, override.operation, key.operation)) return override.name;
        }

        var writer = schema.name_writer();

        try naming.field_name_write(&writer, key.parameter);

        return schema.name_commit(&writer);
    }

    fn query_shape_expression(schema: *Schema, shape: QueryShape) Error!u32 {
        assert(schema.expression_count <= expression_count_max);
        assert(schema.type_count > 0);

        const platform = schema.type_named("OCIPlatform") orelse return error.DefinitionMissing;

        return switch (shape) {
            .filters => schema.expression_chain(&.{
                .{ .map = none },
                .{ .sequence = none },
                .string,
            }),
            .platform => schema.expression_add(.{ .named = platform }),
            .platform_list => schema.expression_chain(&.{
                .{ .sequence = none },
                .{ .named = platform },
            }),
            .raw => schema.expression_add(.raw),
            .string_list => schema.expression_chain(&.{ .{ .sequence = none }, .string }),
            .string_map => schema.expression_chain(&.{ .{ .map = none }, .string }),
            .string_map_nullable => schema.expression_chain(&.{
                .{ .map = none },
                .{ .optional = none },
                .string,
            }),
        };
    }

    fn expression_chain(schema: *Schema, chain: []const Expression) Error!u32 {
        assert(chain.len > 0);
        assert(chain.len <= chain_depth_max);

        const head = try schema.expression_add(chain[0]);
        var hole = head;

        for (chain[1..]) |expression| {
            const created = try schema.expression_add(expression);

            schema.expression_link(.{ .child = created, .hole = hole });
            hole = created;
        }

        assert(head < schema.expression_count);

        return head;
    }

    fn response_of(schema: *Schema, pascal: []const u8, node: Node) Error!u32 {
        assert(pascal.len > 0);
        assert(schema.document.kind_of(node) == .mapping);

        const document = schema.document;
        const responses = document.member(node, "responses") orelse return error.SchemaInvalid;
        const codes = [_][]const u8{ "200", "201", "204", "101" };

        for (codes) |code| {
            const response = document.member(responses, code) orelse continue;
            const content = document.member(response, "schema") orelse return none;

            return schema.expression_of(content, &.{ .owner = pascal, .property = "Response" });
        }

        return none;
    }

    fn message_of(schema: *Schema, identifier: []const u8) Error!u32 {
        assert(identifier.len > 0);
        assert(schema.type_count > 0);

        for (message_types) |message| {
            if (!std.mem.eql(u8, message.operation, identifier)) continue;

            const index = schema.type_named(message.definition) orelse {
                return error.DefinitionMissing;
            };

            return schema.expression_add(.{ .named = index });
        }

        unreachable;
    }
};

fn entries_of(document: *const Document, node: Node) Error!yaml.Entries {
    assert(@backingInt(node) < document.node_count);
    assert(document.root_count() == 1);

    if (document.kind_of(node) != .mapping) return error.SchemaInvalid;
    return document.entries(node);
}

fn items_of(document: *const Document, node: Node) Error!yaml.Items {
    assert(@backingInt(node) < document.node_count);
    assert(document.root_count() == 1);

    if (document.kind_of(node) != .sequence) return error.SchemaInvalid;
    return document.items(node);
}

fn key_text(document: *const Document, entry: Entry) Error![]const u8 {
    assert(@backingInt(entry.key) < document.node_count);
    assert(@backingInt(entry.value) < document.node_count);

    const text = try scalar_text(document, entry.key);
    if (text.len == 0) return error.SchemaInvalid;
    return text;
}

fn member_text(document: *const Document, node: Node, key: []const u8) ?[]const u8 {
    assert(@backingInt(node) < document.node_count);
    assert(key.len > 0);

    const value = document.member(node, key) orelse return null;
    return document.text_of(value);
}

fn member_true(document: *const Document, node: Node, key: []const u8) bool {
    assert(@backingInt(node) < document.node_count);
    assert(key.len > 0);

    const value = document.member(node, key) orelse return false;
    return document.boolean_of(value) orelse false;
}

fn scalar_text(document: *const Document, node: Node) Error![]const u8 {
    assert(@backingInt(node) < document.node_count);
    assert(document.root_count() == 1);

    return document.text_of(node) orelse error.SchemaInvalid;
}

fn tag_prefix_of(owner: []const u8) []const u8 {
    assert(owner.len > 0);
    assert(tag_prefixes.len > 0);

    for (tag_prefixes) |entry| {
        if (std.mem.eql(u8, entry.owner, owner)) return entry.prefix;
    }

    return "";
}

fn reference_only(document: *const Document, node: Node) ?Node {
    assert(document.kind_of(node) == .mapping);
    assert(document.member(node, "allOf") != null);

    if (document.member(node, "properties") != null) return null;

    const members = document.member(node, "allOf") orelse return null;
    if (document.count_of(members) != 1) return null;

    var iterator = document.items(members);
    const first = iterator.next() orelse return null;
    if (document.member(first, "$ref") == null) return null;
    return first;
}

fn suffix_of(step: Step) []const u8 {
    assert(step != .alias);
    assert(step != .leaf);

    return switch (step) {
        .map => "Value",
        .sequence => "Item",
        .alias, .enumeration, .leaf, .structure => unreachable,
    };
}

fn parts_present(parts: []const []const u8) []const []const u8 {
    assert(parts.len >= 2);
    assert(parts[0].len > 0);

    if (parts[1].len > 0) return parts;
    return parts[0..1];
}

fn step_object(document: *const Document, node: Node) Step {
    assert(document.kind_of(node) == .mapping);
    assert(std.mem.eql(u8, member_text(document, node, "type") orelse "", "object"));

    if (document.member(node, "properties") != null) return .{ .structure = node };

    if (document.member(node, "additionalProperties")) |value| {
        if (document.kind_of(value) == .mapping) return .{ .map = value };
        return .{ .leaf = .raw };
    }

    if (document.member(node, "enum") != null) return .{ .leaf = .empty };
    return .{ .leaf = .raw };
}

fn integer_of(format: ?[]const u8) Error!Integer {
    if (format) |value| assert(value.len <= yaml.limits.source_bytes_max);

    const text = format orelse return .signed_64;

    const table = [_]struct { format: []const u8, integer: Integer }{
        .{ .format = "int", .integer = .signed_64 },
        .{ .format = "int32", .integer = .signed_32 },
        .{ .format = "int64", .integer = .signed_64 },
        .{ .format = "uint16", .integer = .unsigned_16 },
        .{ .format = "uint32", .integer = .unsigned_32 },
        .{ .format = "uint64", .integer = .unsigned_64 },
        .{ .format = "uint8", .integer = .unsigned_8 },
    };

    for (table) |entry| {
        if (std.mem.eql(u8, entry.format, text)) return entry.integer;
    }

    return error.SchemaInvalid;
}

fn scalar_of(document: *const Document, node: Node, kind: []const u8) Error!Expression {
    assert(document.kind_of(node) == .mapping);
    assert(kind.len > 0);

    if (std.mem.eql(u8, kind, "boolean")) return .boolean;
    if (std.mem.eql(u8, kind, "string")) return .string;

    if (std.mem.eql(u8, kind, "integer")) {
        return .{ .integer = try integer_of(member_text(document, node, "format")) };
    }

    return error.ParameterInvalid;
}

fn method_of(text: []const u8) Error!Method {
    assert(text.len > 0);
    assert(text.len <= yaml.limits.source_bytes_max);

    for (std.enums.values(Method)) |method| {
        if (std.mem.eql(u8, @tagName(method), text)) return method;
    }

    return error.SchemaInvalid;
}

fn query_encoding_of(key: *const QueryKey) ?QueryEncoding {
    assert(key.operation.len > 0);
    assert(key.parameter.len > 0);

    for (query_encodings) |encoding| {
        if (!std.mem.eql(u8, encoding.parameter, key.parameter)) continue;
        if (encoding.operation.len == 0) return encoding;
        if (std.mem.eql(u8, encoding.operation, key.operation)) return encoding;
    }

    return null;
}

fn produces_has(document: *const Document, node: Node, needle: []const u8) Error!bool {
    assert(document.kind_of(node) == .mapping);
    assert(needle.len > 0);

    const produces = document.member(node, "produces") orelse return false;
    var iterator = try items_of(document, produces);

    for (0..document.count_of(produces)) |_| {
        const item = iterator.next() orelse break;
        const text = try scalar_text(document, item);
        if (std.mem.find(u8, text, needle) != null) return true;
    }

    return false;
}

fn kind_of(document: *const Document, source: *const KindSource) Error!Kind {
    assert(source.identifier.len > 0);
    assert(document.kind_of(source.node) == .mapping);

    const identifier = source.identifier;

    for (message_types) |message| {
        if (std.mem.eql(u8, message.operation, identifier)) return .messages;
    }

    if (std.mem.eql(u8, identifier, "SystemPing")) return .ping;
    if (std.mem.eql(u8, identifier, "SystemPingHead")) return .ping;
    if (std.mem.eql(u8, identifier, "ContainerArchiveInfo")) return .path_stat;
    if (std.mem.eql(u8, identifier, "ContainerAttachWebsocket")) return .websocket;

    if (try produces_has(document, source.node, "docker.raw-stream")) {
        return if (source.method == .get) .frames else .hijack;
    }

    if (try produces_has(document, source.node, "x-tar")) return .bytes;
    if (try produces_has(document, source.node, "octet-stream")) return .bytes;
    if (source.response != none) return .json;
    return .empty;
}

fn upgrade_of(identifier: []const u8, kind: Kind) Upgrade {
    assert(identifier.len > 0);

    if (kind != .hijack) return .none;
    if (std.mem.eql(u8, identifier, "Session")) return .h2c;
    return .tcp;
}

fn value_less(_: void, left: Value, right: Value) bool {
    assert(left.name.len > 0);
    assert(right.name.len > 0);

    return std.mem.lessThan(u8, left.name, right.name);
}

fn field_less(_: void, left: Field, right: Field) bool {
    assert(left.name.len > 0);
    assert(right.name.len > 0);

    return std.mem.lessThan(u8, left.name, right.name);
}

fn parameter_less(_: void, left: Parameter, right: Parameter) bool {
    assert(left.name.len > 0);
    assert(right.name.len > 0);

    return std.mem.lessThan(u8, left.name, right.name);
}

const testing = std.testing;

const TestDocument = yaml.DocumentType(.{
    .anchor_count_max = 4,
    .comment_count_max = null,
    .node_count_max = 512,
    .text_bytes_max = 16 * 1024,
});

const TestSpecification = struct {
    document: TestDocument,
    schema: Schema,
};

const RefusalCase = struct {
    expected: Error,
    source: []const u8,
};

const enumeration_value_long: [naming.word_bytes_max * naming.word_count_max + 1]u8 = @splat('a');
const operation_close = "}}}\n";
const operation_open = "definitions: {}\npaths: {/a: {get: {operationId: A, ";
const parameters_format_empty = "parameters: [{in: query, name: x, type: integer, format: \"\"}]";
const structure_close = "}}\npaths: {/a: {get: {operationId: A, responses: {}}}}\n";
const structure_open = "definitions: {A: {type: object, ";

const specification_sample =
    \\definitions:
    \\  AuthConfig:
    \\    type: object
    \\    properties:
    \\      username: {type: string}
    \\  PushImageInfo:
    \\    type: object
    \\    properties:
    \\      status: {type: string}
    \\  Port:
    \\    type: object
    \\    properties:
    \\      PrivatePort: {type: integer, format: uint16}
    \\      Type:
    \\        type: string
    \\        enum: ["tcp", 'udp', sctp]
    \\paths:
    \\  /containers/{id}/json:
    \\    get:
    \\      operationId: ContainerInspect
    \\      produces: [application/json]
    \\      parameters:
    \\        - {name: id, in: path, required: true, type: string}
    \\        - {name: size, in: query, required: true, type: boolean}
    \\        - {name: all, in: query, type: boolean}
    \\      responses:
    \\        200:
    \\          schema:
    \\            $ref: "#/definitions/Port"
    \\
;

const operations_absent =
    \\definitions:
    \\  AuthConfig: {type: object, properties: {username: {type: string}}}
    \\  PushImageInfo: {type: object, properties: {status: {type: string}}}
    \\paths: {}
    \\
;

const refusal_cases = [_]RefusalCase{
    .{ .expected = error.SchemaInvalid, .source = "" },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {}\n---\ndefinitions: {}\n" },
    .{ .expected = error.SchemaInvalid, .source = "- definitions\n" },
    .{ .expected = error.SchemaInvalid, .source = "definitions: []\n" },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {\"\": {type: object}}\n" },
    .{ .expected = error.SchemaInvalid, .source = "definitions:\n  ? [a]\n  : {type: object}\n" },
    .{ .expected = error.ReferenceInvalid, .source = "definitions: {A: {$ref: \"\"}}\n" },
    .{
        .expected = error.ReferenceInvalid,
        .source = "definitions: {A: {$ref: \"#/definitions/\"}}",
    },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {A: {allOf: {}}}\n" },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {A: {type: string, enum: {}}}\n" },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {A: {type: string, enum: []}}\n" },
    .{
        .expected = error.SchemaInvalid,
        .source = "definitions: {A: {type: string, enum: [{}]}}\n",
    },
    .{
        .expected = error.NameInvalid,
        .source = "definitions: {A: {type: string, enum: [" ++ enumeration_value_long ++ "]}}\n",
    },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {}\n" },
    .{ .expected = error.SchemaInvalid, .source = operations_absent },
    .{ .expected = error.SchemaInvalid, .source = "definitions: {}\npaths: {/a: []}\n" },
    .{
        .expected = error.SchemaInvalid,
        .source = "definitions: {}\npaths: {/a: {get: {operationId: \"\"}}}",
    },
    .{
        .expected = error.SchemaInvalid,
        .source = "definitions: {}\npaths: {/a: {getgetgetgetget: {}}}\n",
    },
    .{
        .expected = error.SchemaInvalid,
        .source = operation_open ++ "parameters: {}" ++ operation_close,
    },
    .{
        .expected = error.ParameterInvalid,
        .source = operation_open ++ "parameters: [{in: \"\", name: x}]" ++ operation_close,
    },
    .{
        .expected = error.ParameterInvalid,
        .source = operation_open ++ "parameters: [{in: query, name: \"\"}]" ++ operation_close,
    },
    .{
        .expected = error.SchemaInvalid,
        .source = operation_open ++ parameters_format_empty ++ operation_close,
    },
    .{
        .expected = error.SchemaInvalid,
        .source = operation_open ++ "produces: x, responses: {}" ++ operation_close,
    },
    .{
        .expected = error.SchemaInvalid,
        .source = structure_open ++ "properties: []" ++ structure_close,
    },
    .{
        .expected = error.SchemaInvalid,
        .source = structure_open ++ "properties: {\"\": {type: string}}" ++ structure_close,
    },
};

fn test_build(specification: *TestSpecification, source: []const u8) !void {
    assert(source.len <= 16 * 1024);
    assert(specification.schema.names.len == name_bytes_max);

    try specification.document.parse(source, .{ .schema = .core });
    try specification.schema.build(&specification.document.base);
}

test "a specification's operation and its parameters are read into the schema" {
    const specification = try testing.allocator.create(TestSpecification);
    defer testing.allocator.destroy(specification);

    try test_build(specification, specification_sample);

    const schema = &specification.schema;

    try testing.expectEqual(@as(u32, 1), schema.operation_count);

    const operation = &schema.operations[0];

    try testing.expectEqual(Method.get, operation.method);
    try testing.expectEqual(Kind.json, operation.kind);
    try testing.expectEqualStrings("container_inspect", operation.function_name);
    try testing.expectEqualStrings("/containers/{id}/json", operation.path);
    try testing.expectEqualStrings("id", operation.path_parameter);

    const port = schema.type_named("Port") orelse return error.TestUnexpectedResult;

    try testing.expectEqual(Expression{ .named = port }, schema.expressions[operation.response]);

    const parameters = schema.parameters_of(operation);

    try testing.expectEqual(@as(usize, 2), parameters.len);
    try testing.expectEqualStrings("all", parameters[0].json_name);
    try testing.expect(!parameters[0].required);
    try testing.expectEqualStrings("size", parameters[1].json_name);
    try testing.expect(parameters[1].required);
}

test "a specification's definitions become structures and enumerations" {
    const specification = try testing.allocator.create(TestSpecification);
    defer testing.allocator.destroy(specification);

    try test_build(specification, specification_sample);

    const schema = &specification.schema;
    const port = schema.type_named("Port") orelse return error.TestUnexpectedResult;
    const fields = schema.fields_of(port);

    try testing.expectEqual(@as(usize, 2), fields.len);
    try testing.expectEqualStrings("kind", fields[0].name);
    try testing.expectEqualStrings("Type", fields[0].json_name);
    try testing.expectEqualStrings("private_port", fields[1].name);
    try testing.expectEqualStrings("PrivatePort", fields[1].json_name);

    const port_type = schema.type_named("PortType") orelse return error.TestUnexpectedResult;
    const values = schema.values_of(port_type);
    const integer: Expression = .{ .integer = .unsigned_16 };
    const named: Expression = .{ .named = port_type };

    try testing.expectEqual(named, schema.expressions[fields[0].expression]);
    try testing.expectEqual(integer, schema.expressions[fields[1].expression]);
    try testing.expectEqual(@as(usize, 3), values.len);
    try testing.expectEqualStrings("sctp", values[0].json_name);
    try testing.expectEqualStrings("tcp", values[1].json_name);
    try testing.expectEqualStrings("udp", values[2].json_name);
}

test "a malformed specification is refused with an error rather than a failed assertion" {
    const specification = try testing.allocator.create(TestSpecification);
    defer testing.allocator.destroy(specification);

    for (refusal_cases) |case| {
        testing.expectError(case.expected, test_build(specification, case.source)) catch |err| {
            std.debug.print("refused differently: {s}\n", .{case.source});

            return err;
        };
    }
}
