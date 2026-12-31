const std = @import("std");

const bounded = @import("bounded");
const docker = @import("docker.zig");
const stream_module = @import("stream.zig");

const assert = std.debug.assert;

const api = docker.api;
const model = docker.model;

const Client = docker.Client;
const EntryType = docker.EntryType;

const archive_name = "hello.txt";
const archive_path = "/tmp/" ++ archive_name;
const archive_text = "archive round trip\n";
const attach_text = "ping attach\n";
const desktop_name = "Docker Desktop";
const desktop_websocket_text = "Docker Desktop does not forward attach websocket frames";
const execution_text = "hello exec\n";
const exit_failure: u8 = 1;
const exit_success: u8 = 0;
const frame_buffer_bytes: u32 = 64 * 1024;
const identifier_bytes_max: u32 = 128;
const identifier_count_max: u32 = 64;
const image_repository = "alpine";
const image_tag = "3.20";
const image_base = image_repository ++ ":" ++ image_tag;
const label_key = "docker-zig.integration";
const message_count_max: u32 = 1 << 20;
const name_bytes_max: u32 = 128;
const name_prefix = "docker-zig-integration-";
const output_bytes_max: u32 = 256 * 1024;
const poll_attempt_count_max: u32 = 100;
const poll_delay_ms: i64 = 100;

const region_entry_count_max: u32 = @divFloor(
    docker.limits.region_bytes_max,
    @sizeOf(EntryType([]const u8)),
);

const run_bytes: u32 = 16;
const scratch_bytes: u32 = 1024 * 1024;
const scratch_half_bytes: u32 = @divExact(scratch_bytes, 2);
const transfer_bytes_max: u32 = 128 * 1024 * 1024;
const usage_text = "usage: integration [scenario...]";
const websocket_text = "socket ready";

comptime {
    assert(transfer_bytes_max > scratch_bytes);
    assert(frame_buffer_bytes <= output_bytes_max);
    assert(name_prefix.len + run_bytes + 1 + 16 < name_bytes_max);
    assert(identifier_count_max >= 16);
}

const Identifier = bounded.ArrayType(u8, identifier_bytes_max);
const Identifiers = bounded.ArrayType(Identifier, identifier_count_max);
const Name = bounded.ArrayType(u8, name_bytes_max);
const Output = bounded.ArrayType(u8, output_bytes_max);
const Filters = [1]EntryType([]const []const u8);

const Scenario = enum {
    archive,
    attach,
    build,
    commit,
    container,
    distribution,
    exec,
    image,
    network,
    plugin,
    resize,
    swarm,
    system,
    transfer,
    volume,
    websocket,
};

const Scenarios = std.EnumSet(Scenario);

const scenario_order = [_]Scenario{
    .system,
    .image,
    .container,
    .exec,
    .attach,
    .archive,
    .resize,
    .websocket,
    .volume,
    .network,
    .build,
    .commit,
    .transfer,
    .swarm,
    .plugin,
    .distribution,
};

const requirements = std.EnumArray(Scenario, ?Scenario).init(.{
    .archive = .container,
    .attach = .image,
    .build = .image,
    .commit = .container,
    .container = .image,
    .distribution = null,
    .exec = .container,
    .image = null,
    .network = .container,
    .plugin = null,
    .resize = .image,
    .swarm = null,
    .system = null,
    .transfer = .build,
    .volume = null,
    .websocket = .image,
});

comptime {
    assert(scenario_order.len == std.enums.values(Scenario).len);

    for (scenario_order, 0..) |scenario, index| {
        if (requirements.get(scenario)) |requirement| {
            assert(std.mem.findScalar(Scenario, scenario_order[0..index], requirement) != null);
        }
    }
}

const ArchiveFile = struct {
    content: []const u8,
    name: []const u8,
};

const archive_file: ArchiveFile = .{ .content = archive_text, .name = archive_name };
const delete_forced: api.ContainerDeleteQuery = .{ .force = true, .volumes = true };

const Creation = struct {
    body: model.ContainerCreateBody,
    name: []const u8,
};

const Clients = struct {
    client: *Client,
    io: std.Io,
    other: *Client,
};

const Tally = struct {
    failed: u32,
    passed: u32,
    skipped: u32,
};

const Context = struct {
    client: *Client,
    desktop: bool,
    errors: Output,
    filter_values: [1][]const u8,
    filter_values_stale: [1][]const u8,
    image_pulled: bool,
    io: std.Io,
    label_filter: Name,
    main: Identifier,
    other: *Client,
    output: Output,
    run: [run_bytes]u8,
    scratch: [scratch_bytes]u8,
    transfer: [transfer_bytes_max]u8,

    fn name_of(context: *const Context, suffix: []const u8) Name {
        assert(suffix.len > 0);
        assert(suffix.len <= 16);

        var result: Name = .empty;

        result.push_slice_assume_capacity(name_prefix);
        result.push_slice_assume_capacity(&context.run);
        result.push_slice_assume_capacity("-");
        result.push_slice_assume_capacity(suffix);

        assert(result.count > name_prefix.len);

        return result;
    }

    fn labels(context: *const Context) [1]EntryType([]const u8) {
        assert(context.run.len == run_bytes);
        assert(label_key.len > 0);

        return .{.{ .key = label_key, .value = &context.run }};
    }

    fn filters(context: *const Context) Filters {
        assert(context.label_filter.count > label_key.len);
        assert(context.filter_values[0].len == context.label_filter.count);

        return .{.{ .key = "label", .value = &context.filter_values }};
    }

    fn filters_stale(context: *const Context) Filters {
        assert(context.filter_values_stale[0].len == label_key.len);
        assert(context.filter_values_stale[0].ptr == label_key.ptr);

        return .{.{ .key = "label", .value = &context.filter_values_stale }};
    }

    fn output_contains(context: *const Context, text: []const u8) bool {
        assert(text.len > 0);
        assert(context.output.count <= output_bytes_max);

        return std.mem.find(u8, context.output.slice(), text) != null;
    }

    fn output_is(context: *const Context, text: []const u8) bool {
        assert(text.len > 0);
        assert(context.output.count <= output_bytes_max);

        return std.mem.eql(u8, context.output.slice(), text);
    }
};

pub fn main(init: std.process.Init) u8 {
    assert(init.minimal.args.vector.len < std.math.maxInt(u32));

    const arguments = init.minimal.args.toSlice(init.arena.allocator()) catch {
        return failed("the arguments could not be read");
    };

    var selection: Scenarios = .empty;

    selection_parse(&selection, arguments[1..]) catch return failed(usage_text);

    const context = init.gpa.create(Context) catch {
        return failed("the context memory is unavailable");
    };

    defer init.gpa.destroy(context);

    const client = init.gpa.create(Client) catch return failed("the client memory is unavailable");
    defer init.gpa.destroy(client);

    const other = init.gpa.create(Client) catch return failed("the client memory is unavailable");
    defer init.gpa.destroy(other);

    const settings = settings_of(init.environ_map) orelse {
        return failed("neither HOME nor USERPROFILE is set");
    };

    for ([_]*Client{ client, other }) |each| {
        each.init(init.io, &settings) catch |err| {
            std.debug.print("integration: the client could not start: {t}\n", .{err});

            return exit_failure;
        };
    }

    context_prepare(context, &.{ .client = client, .io = init.io, .other = other }) catch |err| {
        std.debug.print("integration: the daemon could not be described: {t}\n", .{err});

        return exit_failure;
    };

    const failure_count = scenarios_run(context, &selection);

    assert(client.phase == .idle);

    return if (failure_count == 0) exit_success else exit_failure;
}

fn failed(message: []const u8) u8 {
    assert(message.len > 0);
    assert(exit_failure != exit_success);

    std.debug.print("integration: {s}\n", .{message});

    return exit_failure;
}

fn selection_parse(
    selection: *Scenarios,
    arguments: []const []const u8,
) error{ArgumentsInvalid}!void {
    assert(selection.count() == 0);
    assert(arguments.len < std.math.maxInt(u32));

    if (arguments.len == 0) {
        selection.* = .full;

        return;
    }

    for (arguments) |argument| {
        const scenario = std.meta.stringToEnum(Scenario, argument) orelse {
            return error.ArgumentsInvalid;
        };

        selection.insert(scenario);
    }

    for (0..scenario_order.len) |offset| {
        const scenario = scenario_order[scenario_order.len - 1 - offset];
        if (!selection.contains(scenario)) continue;

        if (requirements.get(scenario)) |requirement| selection.insert(requirement);
    }

    assert(selection_closed(selection));
}

fn selection_closed(selection: *const Scenarios) bool {
    assert(selection.count() > 0);
    assert(requirements.values.len == scenario_order.len);

    for (scenario_order) |scenario| {
        if (!selection.contains(scenario)) continue;

        const requirement = requirements.get(scenario) orelse continue;
        if (!selection.contains(requirement)) return false;
    }

    return true;
}

fn settings_of(environment: *const std.process.Environ.Map) ?docker.Settings {
    assert(environment.count() < std.math.maxInt(u32));

    const home = environment.get("HOME") orelse environment.get("USERPROFILE") orelse return null;
    if (home.len == 0) return null;

    const result: docker.Settings = .{
        .docker_config = environment.get("DOCKER_CONFIG"),
        .docker_context = environment.get("DOCKER_CONTEXT"),
        .docker_host = environment.get("DOCKER_HOST"),
        .docker_tls_verify = environment.get("DOCKER_TLS_VERIFY"),
        .home = home,
    };

    assert(result.home.len > 0);

    return result;
}

fn context_prepare(context: *Context, clients: *const Clients) !void {
    assert(clients.client.phase == .idle);
    assert(clients.other.phase == .idle);

    var seed: [@divExact(run_bytes, 2)]u8 = undefined;

    clients.io.random(&seed);

    context.client = clients.client;
    context.desktop = false;
    context.errors = .empty;
    context.image_pulled = false;
    context.io = clients.io;
    context.label_filter = .empty;
    context.main = .empty;
    context.other = clients.other;
    context.output = .empty;
    context.run = std.fmt.bytesToHex(seed, .lower);

    context.label_filter.push_slice_assume_capacity(label_key);
    context.label_filter.push_slice_assume_capacity("=");
    context.label_filter.push_slice_assume_capacity(&context.run);
    context.filter_values = .{context.label_filter.slice()};
    context.filter_values_stale = .{label_key};

    var information: model.SystemInfo = undefined;

    try api.system_information(context.client, &information);

    const operating_system = information.operating_system orelse "";
    context.desktop = std.mem.eql(u8, operating_system, desktop_name);

    std.debug.print("integration: run {s} against {t}", .{ &context.run, context.client.host });
    std.debug.print(" ({s})\n", .{operating_system});
}

fn scenarios_run(context: *Context, selection: *const Scenarios) u32 {
    assert(context.client.phase == .idle);
    assert(selection.count() > 0);

    var tally: Tally = .{ .failed = 0, .passed = 0, .skipped = 0 };
    var passed: Scenarios = .empty;
    const stale = context.filters_stale();

    sweep(context, &stale) catch |err| {
        tally.failed += 1;

        failure_report(context, "sweep", err);
    };

    for (scenario_order) |scenario| {
        if (!selection.contains(scenario)) continue;

        if (skip_reason_of(context, &passed, scenario)) |reason| {
            std.debug.print("skip {t}: {s}\n", .{ scenario, reason });
            tally.skipped += 1;

            continue;
        }

        scenario_run(context, scenario) catch |err| {
            tally.failed += 1;

            failure_report(context, @tagName(scenario), err);

            continue;
        };

        std.debug.print("pass {t}\n", .{scenario});
        passed.insert(scenario);
        tally.passed += 1;
    }

    cleanup(context) catch |err| {
        tally.failed += 1;

        failure_report(context, "cleanup", err);
    };

    std.debug.print("integration: {d} failed, {d} passed, {d} skipped\n", .{
        tally.failed,
        tally.passed,
        tally.skipped,
    });

    assert(tally.passed + tally.skipped <= selection.count());

    return tally.failed;
}

fn skip_reason_of(
    context: *const Context,
    passed: *const Scenarios,
    scenario: Scenario,
) ?[]const u8 {
    assert(passed.count() < scenario_order.len);
    assert(context.client.phase == .idle);

    if (requirements.get(scenario)) |requirement| {
        if (!passed.contains(requirement)) return "a scenario it requires did not pass";
    }

    if (scenario == .websocket) {
        if (context.desktop) return desktop_websocket_text;
    }

    return null;
}

fn failure_report(context: *const Context, name: []const u8, err: anyerror) void {
    assert(name.len > 0);
    assert(@errorName(err).len > 0);

    const diagnostic = &context.client.diagnostic;

    std.debug.print("FAIL {s}: {t} (status {d}: {s})\n", .{
        name,
        err,
        diagnostic.status,
        diagnostic.message.slice(),
    });
}

fn scenario_run(context: *Context, scenario: Scenario) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    switch (scenario) {
        .archive => try archive_scenario(context),
        .attach => try attach_scenario(context),
        .build => try build_scenario(context),
        .commit => try commit_scenario(context),
        .container => try container_scenario(context),
        .distribution => try distribution_scenario(context),
        .exec => try execution_scenario(context),
        .image => try image_scenario(context),
        .network => try network_scenario(context),
        .plugin => try plugin_scenario(context),
        .resize => try resize_scenario(context),
        .swarm => try swarm_scenario(context),
        .system => try system_scenario(context),
        .transfer => try transfer_scenario(context),
        .volume => try volume_scenario(context),
        .websocket => try websocket_scenario(context),
    }

    assert(context.client.phase == .idle);
}

fn check(condition: bool, comptime what: []const u8) error{CheckFailed}!void {
    comptime assert(what.len > 0);

    if (condition) return;

    std.debug.print("check failed: {s}\n", .{what});

    return error.CheckFailed;
}

fn count_of(comptime T: type, items: ?[]const T) u32 {
    comptime assert(@sizeOf(T) > 0);
    assert(items == null or items.?.len * @sizeOf(T) <= docker.limits.region_bytes_max);

    const present = items orelse return 0;
    const result: u32 = @intCast(present.len);

    assert(@as(u64, result) * @sizeOf(T) <= docker.limits.region_bytes_max);

    return result;
}

fn identifier_set(target: *Identifier, value: ?[]const u8) !void {
    assert(target.count <= identifier_bytes_max);
    assert(value == null or value.?.len <= docker.limits.body_response_bytes_max);

    const text = value orelse return error.CheckFailed;

    try check(text.len > 0, "an identifier is present");

    target.set(text) catch return error.CheckFailed;

    assert(target.count == text.len);
}

fn identifiers_collect(
    comptime Item: type,
    comptime field: []const u8,
    items: []const Item,
    target: *Identifiers,
) !void {
    comptime assert(@hasField(Item, field));
    assert(items.len * @sizeOf(Item) <= docker.limits.region_bytes_max);
    assert(target.count == 0);

    if (items.len > identifier_count_max) return error.CheckFailed;

    for (items) |*item| {
        const slot = target.push_slot_assume_capacity();

        slot.* = .empty;

        try identifier_set(slot, @field(item, field));
    }

    assert(target.count == items.len);
}

fn label_present(labels: ?[]const EntryType([]const u8), run: []const u8) bool {
    assert(count_of(EntryType([]const u8), labels) <= region_entry_count_max);
    assert(run.len == run_bytes);

    for (labels orelse return false) |label| {
        if (std.mem.eql(u8, label.key, label_key)) return std.mem.eql(u8, label.value, run);
    }

    return false;
}

fn messages_drain(comptime Message: type, stream: *docker.MessageStreamType(Message)) !u32 {
    comptime assert(@hasDecl(Message, "json"));
    assert(stream.client.phase == .streaming);
    defer stream.close();

    var message: Message = undefined;
    var count: u32 = 0;

    for (0..message_count_max) |_| {
        if (!try stream.next(&message)) break;

        count += 1;
    } else return error.CheckFailed;

    assert(count < message_count_max);

    return count;
}

fn frames_collect(context: *Context, stream: *docker.FrameStream) !void {
    assert(stream.client.phase == .streaming);
    assert(context.output.count <= output_bytes_max);
    defer stream.close();

    try frames_read(context, &stream.frames);
}

fn frames_read(context: *Context, frames: *stream_module.FrameReader) !void {
    assert(frames.reader.buffer.len > 0);
    assert(context.errors.count <= output_bytes_max);

    var buffer: [frame_buffer_bytes]u8 = undefined;

    context.output.clear();
    context.errors.clear();

    for (0..message_count_max) |_| {
        switch (try frames.next(&buffer)) {
            .end => return,
            .frame => |frame| switch (frame.kind) {
                .stderr => context.errors.push_slice(frame.bytes) catch return error.CheckFailed,
                .stdin, .system => {},
                .stdout => context.output.push_slice(frame.bytes) catch return error.CheckFailed,
            },
        }
    }

    return error.CheckFailed;
}

fn poll_delay(context: *const Context) !void {
    comptime assert(poll_delay_ms > 0);

    try context.io.sleep(.fromMilliseconds(poll_delay_ms), .awake);

    assert(context.client.phase == .idle);
}

fn body_collect(body: *docker.ByteStream, target: []u8) ![]const u8 {
    assert(target.len > 0);
    assert(body.client.phase == .streaming);

    var length: u32 = 0;

    for (0..target.len + 1) |_| {
        if (length == target.len) return error.CheckFailed;

        const count = try body.read(target[length..]);
        if (count == 0) return target[0..length];

        length += count;
    }

    unreachable;
}

fn container_create(context: *Context, creation: *const Creation, target: *Identifier) !void {
    assert(creation.name.len > 0);
    assert(context.client.phase == .idle);

    var created: model.ContainerCreateResponse = undefined;

    try api.container_create(context.client, &.{ .name = creation.name }, &creation.body, &created);
    try identifier_set(target, created.id);
}

fn system_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    var ping: docker.Ping = undefined;

    try api.system_ping(client, &ping);
    try check(ping.api_version.count > 0, "the ping reports an API version");
    try api.system_ping_head(client, &ping);
    try client.version_negotiate(&ping);

    var daemon: model.SystemVersion = undefined;

    try api.system_version(client, &daemon);
    try check(daemon.api_version != null, "the version reports an API version");

    var information: model.SystemInfo = undefined;

    try api.system_information(client, &information);
    try check(information.containers != null, "the information reports a container count");

    var usage: model.SystemDataUsageResponse = undefined;

    try api.system_data_usage(client, &.{ .object_types = &.{"volume"} }, &usage);
    try system_events_check(context);
}

fn system_events_check(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    var until: [24]u8 = undefined;
    const now = std.Io.Clock.real.now(context.io).toSeconds();
    const until_text = try std.mem.print(&until, "{d}", .{now});
    var events = try api.system_events(context.client, &.{ .since = "1", .until = until_text });

    _ = try messages_drain(model.EventMessage, &events);
}

fn image_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(!context.image_pulled);

    const client = context.client;
    var inspect: model.ImageInspect = undefined;

    api.image_inspect(client, image_base, &.{}, &inspect) catch |err| switch (err) {
        error.NotFound => try image_pull(context),
        else => |other| return other,
    };

    try api.image_inspect(client, image_base, &.{}, &inspect);
    try check(inspect.id != null, "the base image has an identifier");

    var history: []const model.ImageHistoryResponseItem = undefined;

    try api.image_history(client, image_base, &.{}, &history);
    try check(history.len > 0, "the base image has history");
    try image_tag_check(context);
}

fn image_pull(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(!context.image_pulled);

    const query: api.ImageCreateQuery = .{ .from_image = image_repository, .tag = image_tag };
    var pull = try api.image_create(context.client, &query, &.{}, &docker.Upload.none);
    const message_count = try messages_drain(model.CreateImageInfo, &pull);

    try check(message_count > 0, "the pull reports progress");

    context.image_pulled = true;
}

fn image_tag_check(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    const repository = context.name_of("tagged");
    var reference: Name = repository;

    try reference.push_slice(":alias");
    try api.image_tag(client, image_base, &.{ .repository = repository.slice(), .tag = "alias" });

    const reference_filters = [_]EntryType([]const []const u8){
        .{ .key = "reference", .value = &.{reference.slice()} },
    };

    var images: []const model.ImageSummary = undefined;

    try api.image_list(client, &.{ .filters = &reference_filters }, &images);
    try check(images.len == 1, "the tagged image is listed once");

    var deleted: []const model.ImageDeleteResponseItem = undefined;

    try api.image_delete(client, reference.slice(), &.{}, &deleted);
    try check(deleted.len > 0, "deleting the tag reports an untag");
}

fn container_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.main.count == 0);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("main");

    const creation: Creation = .{
        .body = .{
            .command = &.{ "sh", "-c", "echo started; echo problem 1>&2; sleep 300" },
            .exposed_ports = &.{.{ .key = "8080/tcp", .value = .{} }},
            .host_config = .{
                .port_bindings = &.{.{
                    .key = "8080/tcp",
                    .value = &.{.{ .host_ip = "127.0.0.1", .host_port = "" }},
                }},
            },
            .image = image_base,
            .labels = &labels,
        },
        .name = name.slice(),
    };

    try container_create(context, &creation, &context.main);
    try api.container_start(client, context.main.slice(), &.{});
    try container_running_check(context);

    const filters = context.filters();
    var containers: []const model.ContainerSummary = undefined;

    try api.container_list(client, &.{ .filters = &filters }, &containers);
    try check(containers.len == 1, "the running container is listed once by label");

    var top: model.ContainerTopResponse = undefined;

    try api.container_top(client, context.main.slice(), &.{}, &top);
    try check(count_of([]const u8, top.titles) > 0, "the process table has titles");
    try container_logs_check(context);
    try container_statistics_check(context);

    var changes: []const model.FilesystemChange = undefined;

    try api.container_changes(client, context.main.slice(), &changes);
    try container_lifecycle_check(context);
}

fn container_running_check(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    var inspect: model.ContainerInspectResponse = undefined;

    try api.container_inspect(context.client, context.main.slice(), &.{}, &inspect);

    const state = inspect.state orelse return error.CheckFailed;
    const config = inspect.config orelse return error.CheckFailed;
    const settings = inspect.network_settings orelse return error.CheckFailed;
    const ports = settings.ports orelse return error.CheckFailed;

    try check(state.running orelse false, "the container is running");
    try check(label_present(config.labels, &context.run), "the container carries the run label");
    try check(ports.len == 1, "the container publishes one port");

    const bindings = ports[0].value orelse return error.CheckFailed;

    try check(bindings.len > 0, "the published port has a binding");

    const host_port = bindings[0].host_port orelse return error.CheckFailed;

    try check(host_port.len > 0, "the binding has a host port");
}

fn container_logs_check(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const query: api.ContainerLogsQuery = .{ .stderr = true, .stdout = true };

    for (0..poll_attempt_count_max) |_| {
        var logs = try api.container_logs(context.client, context.main.slice(), &query);

        try frames_collect(context, &logs);

        if (context.output_contains("started")) {
            if (std.mem.find(u8, context.errors.slice(), "problem") != null) return;
        }

        try poll_delay(context);
    }

    return error.CheckFailed;
}

fn container_statistics_check(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const query: api.ContainerStatisticsQuery = .{ .one_shot = true, .stream = false };

    var statistics = try api.container_statistics(context.client, context.main.slice(), &query);
    defer statistics.close();

    var message: model.ContainerStatsResponse = undefined;

    try check(try statistics.next(&message), "one statistics sample arrives");
    try check(message.read != null, "the sample carries its read time");
}

fn container_lifecycle_check(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.main.count > 0);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("lifecycle");
    var identifier: Identifier = .empty;

    const creation: Creation = .{
        .body = .{ .command = &.{ "sleep", "300" }, .image = image_base, .labels = &labels },
        .name = name.slice(),
    };

    try container_create(context, &creation, &identifier);

    const id = identifier.slice();

    try api.container_start(client, id, &.{});
    try api.container_pause(client, id);
    try container_state_check(context, id, .paused);
    try api.container_unpause(client, id);
    try container_update_check(context, id);

    const renamed = context.name_of("renamed");

    try api.container_rename(client, id, &.{ .name = renamed.slice() });
    try api.container_restart(client, id, &.{ .timeout = 1 });
    try container_state_check(context, id, .running);
    try api.container_kill(client, id, &.{ .signal = "SIGKILL" });

    var waited: model.ContainerWaitResponse = undefined;

    try api.container_wait(client, id, &.{ .condition = "not-running" }, &waited);
    try check(waited.status_code == 137, "a killed container exits with 137");
    try container_export_check(context, id);
    try container_prune_check(context);
}

fn container_state_check(
    context: *Context,
    id: []const u8,
    status: model.ContainerStateStatus,
) !void {
    assert(id.len > 0);
    assert(status != .unrecognized);

    var inspect: model.ContainerInspectResponse = undefined;

    try api.container_inspect(context.client, id, &.{}, &inspect);

    const state = inspect.state orelse return error.CheckFailed;

    try check(state.status == status, "the container reaches the expected state");
}

fn container_update_check(context: *Context, id: []const u8) !void {
    assert(id.len > 0);
    assert(context.client.phase == .idle);

    const update: model.ContainerUpdateBody = .{
        .restart_policy = .{ .name = .on_failure, .retry_count_maximum = 2 },
    };

    var updated: model.ContainerUpdateResponse = undefined;

    try api.container_update(context.client, id, &update, &updated);

    var inspect: model.ContainerInspectResponse = undefined;

    try api.container_inspect(context.client, id, &.{}, &inspect);

    const host_config = inspect.host_config orelse return error.CheckFailed;
    const policy = host_config.restart_policy orelse return error.CheckFailed;

    try check(policy.name == .on_failure, "the update sets the restart policy");
    try check(policy.retry_count_maximum == 2, "the update sets the retry count");
}

fn container_export_check(context: *Context, id: []const u8) !void {
    assert(id.len > 0);
    assert(context.client.phase == .idle);

    var exported = try api.container_export(context.client, id);
    defer exported.close();

    const header = context.scratch[0..512];
    var length: u32 = 0;

    for (0..header.len) |_| {
        if (length == header.len) break;

        const count = try exported.read(header[length..]);
        if (count == 0) break;

        length += count;
    }

    try check(length == header.len, "the export carries at least one tar header");
    try check(std.mem.eql(u8, header[257..262], "ustar"), "the export is a tar archive");
}

fn container_prune_check(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.main.count > 0);

    const filters = context.filters();
    var pruned: model.ContainerPruneResponse = undefined;

    try api.container_prune(context.client, &.{ .filters = &filters }, &pruned);

    const deleted_count = count_of([]const u8, pruned.containers_deleted);

    try check(deleted_count == 1, "the prune removes the stopped container");
}

fn execution_scenario(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const configuration: model.ExecConfig = .{
        .attach_stderr = true,
        .attach_stdin = true,
        .attach_stdout = true,
        .command = &.{ "sh", "-c", "cat; echo done 1>&2" },
    };

    var execution: Identifier = .empty;

    try execution_create(context, &configuration, &execution);
    try execution_echo_read(context, execution.slice());
    try check(context.output_is(execution_text), "the exec echoes its input");
    try check(std.mem.eql(u8, context.errors.slice(), "done\n"), "the exec writes to stderr");
    try execution_exit_check(context, execution.slice());
    try execution_terminal_check(context);
}

fn execution_create(
    context: *Context,
    configuration: *const model.ExecConfig,
    target: *Identifier,
) !void {
    assert(configuration.command != null);
    assert(target.count == 0);

    var created: model.IDResponse = undefined;

    try api.execution_create(context.client, context.main.slice(), configuration, &created);
    try identifier_set(target, created.id);
}

fn execution_echo_read(context: *Context, execution: []const u8) !void {
    assert(execution.len > 0);
    assert(context.client.phase == .idle);

    const configuration: model.ExecStartConfig = .{ .detach = false, .tty = false };

    var hijack = try api.execution_start(context.client, execution, &configuration);
    defer hijack.close();

    try hijack.input().writeAll(execution_text);
    try hijack.input_close();
    try frames_read(context, &hijack.frames);
}

fn execution_exit_check(context: *Context, execution: []const u8) !void {
    assert(execution.len > 0);
    assert(context.client.phase == .idle);

    for (0..poll_attempt_count_max) |_| {
        var inspect: model.ExecInspectResponse = undefined;

        try api.execution_inspect(context.client, execution, &inspect);

        if (!(inspect.running orelse true)) {
            return check(inspect.exit_code == 0, "the exec exits cleanly");
        }

        try poll_delay(context);
    }

    return error.CheckFailed;
}

fn execution_terminal_check(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const configuration: model.ExecConfig = .{
        .attach_stdout = true,
        .command = &.{ "sh", "-c", "sleep 1; stty size" },
        .tty = true,
    };

    var execution: Identifier = .empty;

    try execution_create(context, &configuration, &execution);
    try execution_terminal_read(context, execution.slice());
    try check(context.output_contains("40 120"), "the resize reaches the terminal");
    try execution_exit_check(context, execution.slice());
}

fn execution_terminal_read(context: *Context, execution: []const u8) !void {
    assert(execution.len > 0);
    assert(context.other.phase == .idle);

    const configuration: model.ExecStartConfig = .{ .detach = false, .tty = true };

    var hijack = try api.execution_start(context.client, execution, &configuration);
    defer hijack.close();

    try check(!hijack.frames.multiplexed, "a terminal exec streams raw output");
    try api.execution_resize(context.other, execution, &.{ .height = 40, .width = 120 });
    try frames_read(context, &hijack.frames);
}

fn attach_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("attach");
    var identifier: Identifier = .empty;

    const creation: Creation = .{
        .body = .{
            .attach_stderr = true,
            .attach_stdin = true,
            .attach_stdout = true,
            .command = &.{"cat"},
            .image = image_base,
            .labels = &labels,
            .open_stdin = true,
            .stdin_once = true,
        },
        .name = name.slice(),
    };

    try container_create(context, &creation, &identifier);
    try api.container_start(client, identifier.slice(), &.{});
    try attach_echo_read(context, identifier.slice());
    try check(context.output_is(attach_text), "the attached container echoes its input");

    var waited: model.ContainerWaitResponse = undefined;

    try api.container_wait(client, identifier.slice(), &.{ .condition = "not-running" }, &waited);
    try check(waited.status_code == 0, "the attached container exits cleanly");
    try api.container_delete(client, identifier.slice(), &delete_forced);
}

fn attach_echo_read(context: *Context, id: []const u8) !void {
    assert(id.len > 0);
    assert(context.client.phase == .idle);

    const query: api.ContainerAttachQuery = .{
        .stderr = true,
        .stdin = true,
        .stdout = true,
        .stream = true,
    };

    var hijack = try api.container_attach(context.client, id, &query);
    defer hijack.close();

    try hijack.input().writeAll(attach_text);
    try hijack.input_close();
    try frames_read(context, &hijack.frames);
}

fn archive_scenario(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const client = context.client;
    const id = context.main.slice();
    const tar = try archive_build(context.scratch[0..scratch_half_bytes], &archive_file);
    var reader: std.Io.Reader = .fixed(tar);
    const upload: docker.Upload = .{ .content_length = tar.len, .reader = &reader };

    try api.container_archive_put(client, id, &.{ .path = "/tmp" }, &upload);

    var stat: docker.PathStat = undefined;

    try api.container_archive_information(client, id, &.{ .path = archive_path }, &stat);
    try check(stat.size == archive_text.len, "the archived file has its size");
    try check(std.mem.eql(u8, stat.name orelse "", archive_name), "the archived file has its name");
    try archive_content_check(context, id);
}

fn archive_build(target: []u8, file: *const ArchiveFile) ![]const u8 {
    assert(file.name.len > 0);
    assert(target.len > file.content.len + 1024);

    var writer: std.Io.Writer = .fixed(target);
    var tar: std.tar.Writer = .{ .prefix = "", .underlying_writer = &writer };

    try tar.writeFileBytes(file.name, file.content, .{ .mode = 0o644, .mtime = 0 });
    try tar.finishPedantically();

    const result = writer.buffered();

    assert(result.len % 512 == 0);

    return result;
}

fn archive_content_check(context: *Context, id: []const u8) !void {
    assert(id.len > 0);
    assert(context.client.phase == .idle);

    var archive = try api.container_archive(context.client, id, &.{ .path = archive_path });
    defer archive.close();

    const received = try body_collect(&archive, context.scratch[scratch_half_bytes..]);
    var reader: std.Io.Reader = .fixed(received);
    var file_name: [std.Io.Dir.max_path_bytes]u8 = undefined;
    var link_name: [std.Io.Dir.max_path_bytes]u8 = undefined;

    var iterator: std.tar.Iterator = .init(&reader, .{
        .file_name_buffer = &file_name,
        .link_name_buffer = &link_name,
    });

    const file = (try iterator.next()) orelse return error.CheckFailed;
    var content: [256]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&content);

    try iterator.streamRemaining(file, &writer);
    try check(std.mem.eql(u8, writer.buffered(), archive_text), "the archive round trips its file");
}

fn resize_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("resize");
    var identifier: Identifier = .empty;

    const creation: Creation = .{
        .body = .{
            .command = &.{ "sh", "-c", "sleep 2; stty size" },
            .image = image_base,
            .labels = &labels,
            .tty = true,
        },
        .name = name.slice(),
    };

    try container_create(context, &creation, &identifier);

    const id = identifier.slice();

    try api.container_start(client, id, &.{});
    try api.container_resize(client, id, &.{ .height = 30, .width = 100 });

    var waited: model.ContainerWaitResponse = undefined;

    try api.container_wait(client, id, &.{ .condition = "not-running" }, &waited);

    var logs = try api.container_logs(client, id, &.{ .stdout = true });

    try frames_collect(context, &logs);
    try check(!logs.frames.multiplexed, "a terminal container logs raw output");
    try check(context.output_contains("30 100"), "the resize reaches the terminal");
    try api.container_delete(client, id, &delete_forced);
}

fn websocket_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(!context.desktop);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("websocket");
    var identifier: Identifier = .empty;

    const creation: Creation = .{
        .body = .{
            .command = &.{ "sh", "-c", "sleep 1; echo " ++ websocket_text },
            .image = image_base,
            .labels = &labels,
        },
        .name = name.slice(),
    };

    try container_create(context, &creation, &identifier);
    try api.container_start(client, identifier.slice(), &.{});
    try websocket_read(context, identifier.slice());
    try check(context.output_contains(websocket_text), "the websocket delivers output");
    try api.container_delete(client, identifier.slice(), &delete_forced);
}

fn websocket_read(context: *Context, id: []const u8) !void {
    assert(id.len > 0);
    assert(context.client.phase == .idle);

    const query: api.ContainerAttachWebsocketQuery = .{
        .logs = true,
        .stdout = true,
        .stream = true,
    };

    var socket = try api.container_attach_websocket(context.client, id, &query);

    websocket_collect(context, &socket) catch |err| {
        socket.close();

        return err;
    };

    try socket.close_graceful();
}

fn websocket_collect(context: *Context, socket: *docker.WebSocket) !void {
    assert(socket.client.phase == .hijacked);
    assert(context.output.count <= output_bytes_max);

    var buffer: [frame_buffer_bytes]u8 = undefined;

    context.output.clear();

    for (0..message_count_max) |_| {
        switch (try socket.message_next(&buffer)) {
            .end => return,
            .message => |message| {
                context.output.push_slice(message.bytes) catch return error.CheckFailed;

                if (context.output_contains(websocket_text)) return;
            },
        }
    }

    return error.CheckFailed;
}

fn volume_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("volume");
    const filters = context.filters();
    var created: model.Volume = undefined;

    try api.volume_create(client, &.{ .labels = &labels, .name = name.slice() }, &created);
    try check(std.mem.eql(u8, created.name orelse "", name.slice()), "the volume has its name");

    var inspect: model.Volume = undefined;

    try api.volume_inspect(client, name.slice(), &inspect);
    try check(label_present(inspect.labels, &context.run), "the volume carries the run label");

    var listed: model.VolumeListResponse = undefined;

    try api.volume_list(client, &.{ .filters = &filters }, &listed);

    const listed_count = count_of(model.Volume, listed.volumes);

    try check(listed_count == 1, "the volume is listed once by label");
    try api.volume_delete(client, name.slice(), &.{ .force = false });

    var pruned: model.VolumePruneResponse = undefined;

    try api.volume_prune(client, &.{ .filters = &filters }, &pruned);

    const pruned_count = count_of([]const u8, pruned.volumes_deleted);

    try check(pruned_count == 0, "nothing labeled is left to prune");
}

fn network_scenario(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const client = context.client;
    const labels = context.labels();
    const name = context.name_of("network");

    const request: model.NetworkCreateRequest = .{
        .driver = "bridge",
        .labels = &labels,
        .name = name.slice(),
    };

    var created: model.NetworkCreateResponse = undefined;

    try api.network_create(client, &request, &created);

    var network: Identifier = .empty;

    try identifier_set(&network, created.id);
    try network_membership_check(context, network.slice());

    const filters = context.filters();
    var networks: []const model.Network = undefined;

    try api.network_list(client, &.{ .filters = &filters }, &networks);
    try check(networks.len == 1, "the network is listed once by label");
    try api.network_delete(client, network.slice());

    var pruned: model.NetworkPruneResponse = undefined;

    try api.network_prune(client, &.{ .filters = &filters }, &pruned);

    const pruned_count = count_of([]const u8, pruned.networks_deleted);

    try check(pruned_count == 0, "nothing labeled is left to prune");
}

fn network_membership_check(context: *Context, network: []const u8) !void {
    assert(network.len > 0);
    assert(context.main.count > 0);

    const client = context.client;

    try api.network_connect(client, network, &.{ .container = context.main.slice() });

    var inspect: model.NetworkInspect = undefined;

    try api.network_inspect(client, network, &.{}, &inspect);
    try check(label_present(inspect.labels, &context.run), "the network carries the run label");

    const member_count = count_of(EntryType(model.EndpointResource), inspect.containers);

    try check(member_count == 1, "the network holds the container");
    try api.network_disconnect(client, network, &.{ .container = context.main.slice() });
}

fn build_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    const labels = context.labels();
    const repository = context.name_of("built");
    var dockerfile: bounded.BufferType(name_bytes_max) = .empty;

    try dockerfile.print("FROM {s}\nRUN echo built > /built\n", .{image_base});

    const file: ArchiveFile = .{ .content = dockerfile.slice(), .name = "Dockerfile" };
    const tar = try archive_build(&context.scratch, &file);
    var reader: std.Io.Reader = .fixed(tar);
    const upload: docker.Upload = .{ .content_length = tar.len, .reader = &reader };

    const query: api.ImageBuildQuery = .{
        .force_remove = true,
        .labels = &labels,
        .remove = true,
        .tag = repository.slice(),
    };

    var build = try api.image_build(client, &query, &.{}, &upload);
    const message_count = try messages_drain(model.BuildInfo, &build);

    try check(message_count > 0, "the build reports progress");

    var inspect: model.ImageInspect = undefined;

    try api.image_inspect(client, repository.slice(), &.{}, &inspect);

    const config = inspect.config orelse return error.CheckFailed;

    try check(label_present(config.labels, &context.run), "the built image carries the run label");
}

fn commit_scenario(context: *Context) !void {
    assert(context.main.count > 0);
    assert(context.client.phase == .idle);

    const client = context.client;
    const labels = context.labels();
    const repository = context.name_of("committed");

    const query: api.ImageCommitQuery = .{
        .container = context.main.slice(),
        .pause = true,
        .repository = repository.slice(),
        .tag = "latest",
    };

    var committed: model.IDResponse = undefined;

    try api.image_commit(client, &query, &.{ .labels = &labels }, &committed);
    try check(committed.id != null, "the commit reports an image");

    var inspect: model.ImageInspect = undefined;

    try api.image_inspect(client, repository.slice(), &.{}, &inspect);

    const config = inspect.config orelse return error.CheckFailed;

    try check(label_present(config.labels, &context.run), "the committed image carries the label");
}

fn transfer_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.transfer.len == transfer_bytes_max);

    const client = context.client;
    const repository = context.name_of("built");
    var original: Identifier = .empty;

    try image_identifier_read(context, repository.slice(), &original);

    const archive = try image_save(context, repository.slice());

    try check(archive.len > 1024, "the saved image is a tar archive");

    var deleted: []const model.ImageDeleteResponseItem = undefined;

    try api.image_delete(client, repository.slice(), &.{ .force = true }, &deleted);
    try check(deleted.len > 0, "deleting the image reports its removal");
    try archive_load(context, archive);

    var loaded: Identifier = .empty;

    try image_identifier_read(context, repository.slice(), &loaded);
    try check(std.mem.eql(u8, loaded.slice(), original.slice()), "the loaded image is identical");
}

fn image_identifier_read(context: *Context, name: []const u8, target: *Identifier) !void {
    assert(name.len > 0);
    assert(target.count == 0);

    var inspect: model.ImageInspect = undefined;

    try api.image_inspect(context.client, name, &.{}, &inspect);
    try identifier_set(target, inspect.id);
}

fn image_save(context: *Context, name: []const u8) ![]const u8 {
    assert(name.len > 0);
    assert(context.client.phase == .idle);

    var saved = try api.image_get(context.client, name, &.{});
    defer saved.close();

    const result = try body_collect(&saved, &context.transfer);

    assert(result.len <= transfer_bytes_max);

    return result;
}

fn archive_load(context: *Context, archive: []const u8) !void {
    assert(archive.len > 0);
    assert(context.client.phase == .idle);

    var reader: std.Io.Reader = .fixed(archive);
    const upload: docker.Upload = .{ .content_length = archive.len, .reader = &reader };
    var load = try api.image_load(context.client, &.{ .quiet = true }, &upload);

    _ = try messages_drain(model.BuildInfo, &load);
}

fn swarm_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    const client = context.client;
    var swarm: model.Swarm = undefined;

    if (api.swarm_inspect(client, &swarm)) {
        try check(swarm.id != null, "an active swarm reports its identifier");
    } else |err| {
        try check(err == error.Unavailable, "an inactive swarm answers unavailable");
    }

    var nodes: []const model.Node = undefined;

    api.node_list(client, &.{}, &nodes) catch |err| {
        try check(err == error.Unavailable, "node listing outside a swarm answers unavailable");
    };

    var services: []const model.Service = undefined;

    api.service_list(client, &.{}, &services) catch |err| {
        try check(err == error.Unavailable, "service listing outside a swarm answers unavailable");
    };

    var secrets: []const model.Secret = undefined;

    api.secret_list(client, &.{}, &secrets) catch |err| {
        try check(err == error.Unavailable, "secret listing outside a swarm answers unavailable");
    };
}

fn plugin_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    var plugins: []const model.Plugin = undefined;

    try api.plugin_list(context.client, &.{}, &plugins);

    for (plugins) |plugin| try check(plugin.name != null, "every plugin has a name");
}

fn distribution_scenario(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.run.len == run_bytes);

    var inspect: model.DistributionInspect = undefined;

    try api.distribution_inspect(context.client, image_base, &inspect);

    const descriptor = inspect.descriptor orelse return error.CheckFailed;

    try check(descriptor.digest != null, "the registry reports the image digest");
}

fn cleanup(context: *Context) !void {
    assert(context.client.phase == .idle);
    assert(context.label_filter.count > label_key.len);

    const filters = context.filters();

    try sweep(context, &filters);

    if (!context.image_pulled) return;

    var deleted: []const model.ImageDeleteResponseItem = undefined;

    try api.image_delete(context.client, image_base, &.{}, &deleted);
}

fn sweep(context: *Context, filters: *const Filters) !void {
    assert(context.client.phase == .idle);
    assert(filters[0].value.len == 1);

    var identifiers: Identifiers = .empty;
    var containers: []const model.ContainerSummary = undefined;

    try api.container_list(context.client, &.{ .all = true, .filters = filters }, &containers);
    try identifiers_collect(model.ContainerSummary, "id", containers, &identifiers);

    for (identifiers.slice()) |*identifier| {
        try api.container_delete(context.client, identifier.slice(), &delete_forced);
    }

    try networks_sweep(context, filters);
    try volumes_sweep(context, filters);
    try images_sweep(context, filters);
}

fn networks_sweep(context: *Context, filters: *const Filters) !void {
    assert(context.client.phase == .idle);
    assert(filters[0].value.len == 1);

    var identifiers: Identifiers = .empty;
    var networks: []const model.Network = undefined;

    try api.network_list(context.client, &.{ .filters = filters }, &networks);
    try identifiers_collect(model.Network, "id", networks, &identifiers);

    for (identifiers.slice()) |*identifier| {
        try api.network_delete(context.client, identifier.slice());
    }
}

fn volumes_sweep(context: *Context, filters: *const Filters) !void {
    assert(context.client.phase == .idle);
    assert(filters[0].value.len == 1);

    var names: Identifiers = .empty;
    var listed: model.VolumeListResponse = undefined;

    try api.volume_list(context.client, &.{ .filters = filters }, &listed);
    try identifiers_collect(model.Volume, "name", listed.volumes orelse &.{}, &names);

    for (names.slice()) |*name| {
        try api.volume_delete(context.client, name.slice(), &.{ .force = true });
    }
}

fn images_sweep(context: *Context, filters: *const Filters) !void {
    assert(context.client.phase == .idle);
    assert(filters[0].value.len == 1);

    var identifiers: Identifiers = .empty;
    var images: []const model.ImageSummary = undefined;

    try api.image_list(context.client, &.{ .filters = filters }, &images);
    try identifiers_collect(model.ImageSummary, "id", images, &identifiers);

    for (identifiers.slice()) |*identifier| {
        var deleted: []const model.ImageDeleteResponseItem = undefined;

        try api.image_delete(context.client, identifier.slice(), &.{ .force = true }, &deleted);
    }
}
