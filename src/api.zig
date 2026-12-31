const std = @import("std");

const client_module = @import("client.zig");
const json_module = @import("json");
const model = @import("model.zig");
const stream = @import("stream.zig");

const assert = std.debug.assert;

const ByteStream = stream.ByteStream;
const Client = client_module.Client;
const EntryType = json_module.EntryType;
const Error = client_module.Error;
const FrameStream = stream.FrameStream;
const Hijack = stream.Hijack;
const MessageStreamType = stream.MessageStreamType;
const Raw = json_module.Raw;
const Upload = client_module.Upload;
const WebSocket = stream.WebSocket;

pub const BuildPruneQuery = struct {
    all: ?bool = null,
    filters: ?[]const EntryType([]const []const u8) = null,
    free_space_min: ?i64 = null,
    reserved_space: ?i64 = null,
    used_space_max: ?i64 = null,

    pub const query = .{
        .all = .{ .format = .plain, .name = "all" },
        .filters = .{ .format = .json, .name = "filters" },
        .free_space_min = .{ .format = .plain, .name = "min-free-space" },
        .reserved_space = .{ .format = .plain, .name = "reserved-space" },
        .used_space_max = .{ .format = .plain, .name = "max-used-space" },
    };
};

pub const ConfigListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const ConfigUpdateQuery = struct {
    version: i64,

    pub const query = .{ .version = .{ .format = .plain, .name = "version" } };
};

pub const ContainerArchiveQuery = struct {
    path: []const u8,

    pub const query = .{ .path = .{ .format = .plain, .name = "path" } };
};

pub const ContainerArchiveInformationQuery = struct {
    path: []const u8,

    pub const query = .{ .path = .{ .format = .plain, .name = "path" } };
};

pub const ContainerArchivePutQuery = struct {
    copy_uid_gid: ?[]const u8 = null,
    no_overwrite_directory_non_directory: ?[]const u8 = null,
    path: []const u8,

    pub const query = .{
        .copy_uid_gid = .{ .format = .plain, .name = "copyUIDGID" },
        .no_overwrite_directory_non_directory = .{
            .format = .plain,
            .name = "noOverwriteDirNonDir",
        },
        .path = .{ .format = .plain, .name = "path" },
    };
};

pub const ContainerAttachQuery = struct {
    detach_keys: ?[]const u8 = null,
    logs: ?bool = null,
    stderr: ?bool = null,
    stdin: ?bool = null,
    stdout: ?bool = null,
    stream: ?bool = null,

    pub const query = .{
        .detach_keys = .{ .format = .plain, .name = "detachKeys" },
        .logs = .{ .format = .plain, .name = "logs" },
        .stderr = .{ .format = .plain, .name = "stderr" },
        .stdin = .{ .format = .plain, .name = "stdin" },
        .stdout = .{ .format = .plain, .name = "stdout" },
        .stream = .{ .format = .plain, .name = "stream" },
    };
};

pub const ContainerAttachWebsocketQuery = struct {
    detach_keys: ?[]const u8 = null,
    logs: ?bool = null,
    stderr: ?bool = null,
    stdin: ?bool = null,
    stdout: ?bool = null,
    stream: ?bool = null,

    pub const query = .{
        .detach_keys = .{ .format = .plain, .name = "detachKeys" },
        .logs = .{ .format = .plain, .name = "logs" },
        .stderr = .{ .format = .plain, .name = "stderr" },
        .stdin = .{ .format = .plain, .name = "stdin" },
        .stdout = .{ .format = .plain, .name = "stdout" },
        .stream = .{ .format = .plain, .name = "stream" },
    };
};

pub const ContainerCreateQuery = struct {
    name: ?[]const u8 = null,
    platform: ?[]const u8 = null,

    pub const query = .{
        .name = .{ .format = .plain, .name = "name" },
        .platform = .{ .format = .plain, .name = "platform" },
    };
};

pub const ContainerDeleteQuery = struct {
    force: ?bool = null,
    link: ?bool = null,
    volumes: ?bool = null,

    pub const query = .{
        .force = .{ .format = .plain, .name = "force" },
        .link = .{ .format = .plain, .name = "link" },
        .volumes = .{ .format = .plain, .name = "v" },
    };
};

pub const ContainerInspectQuery = struct {
    size: ?bool = null,

    pub const query = .{ .size = .{ .format = .plain, .name = "size" } };
};

pub const ContainerKillQuery = struct {
    signal: ?[]const u8 = null,

    pub const query = .{ .signal = .{ .format = .plain, .name = "signal" } };
};

pub const ContainerListQuery = struct {
    all: ?bool = null,
    filters: ?[]const EntryType([]const []const u8) = null,
    limit: ?i64 = null,
    size: ?bool = null,

    pub const query = .{
        .all = .{ .format = .plain, .name = "all" },
        .filters = .{ .format = .json, .name = "filters" },
        .limit = .{ .format = .plain, .name = "limit" },
        .size = .{ .format = .plain, .name = "size" },
    };
};

pub const ContainerLogsQuery = struct {
    follow: ?bool = null,
    since: ?i64 = null,
    stderr: ?bool = null,
    stdout: ?bool = null,
    tail: ?[]const u8 = null,
    timestamps: ?bool = null,
    until: ?i64 = null,

    pub const query = .{
        .follow = .{ .format = .plain, .name = "follow" },
        .since = .{ .format = .plain, .name = "since" },
        .stderr = .{ .format = .plain, .name = "stderr" },
        .stdout = .{ .format = .plain, .name = "stdout" },
        .tail = .{ .format = .plain, .name = "tail" },
        .timestamps = .{ .format = .plain, .name = "timestamps" },
        .until = .{ .format = .plain, .name = "until" },
    };
};

pub const ContainerPruneQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const ContainerRenameQuery = struct {
    name: []const u8,

    pub const query = .{ .name = .{ .format = .plain, .name = "name" } };
};

pub const ContainerResizeQuery = struct {
    height: i64,
    width: i64,

    pub const query = .{
        .height = .{ .format = .plain, .name = "h" },
        .width = .{ .format = .plain, .name = "w" },
    };
};

pub const ContainerRestartQuery = struct {
    signal: ?[]const u8 = null,
    timeout: ?i64 = null,

    pub const query = .{
        .signal = .{ .format = .plain, .name = "signal" },
        .timeout = .{ .format = .plain, .name = "t" },
    };
};

pub const ContainerStartQuery = struct {
    detach_keys: ?[]const u8 = null,

    pub const query = .{ .detach_keys = .{ .format = .plain, .name = "detachKeys" } };
};

pub const ContainerStatisticsQuery = struct {
    one_shot: ?bool = null,
    stream: ?bool = null,

    pub const query = .{
        .one_shot = .{ .format = .plain, .name = "one-shot" },
        .stream = .{ .format = .plain, .name = "stream" },
    };
};

pub const ContainerStopQuery = struct {
    signal: ?[]const u8 = null,
    timeout: ?i64 = null,

    pub const query = .{
        .signal = .{ .format = .plain, .name = "signal" },
        .timeout = .{ .format = .plain, .name = "t" },
    };
};

pub const ContainerTopQuery = struct {
    ps_arguments: ?[]const u8 = null,

    pub const query = .{ .ps_arguments = .{ .format = .plain, .name = "ps_args" } };
};

pub const ContainerWaitQuery = struct {
    condition: ?[]const u8 = null,

    pub const query = .{ .condition = .{ .format = .plain, .name = "condition" } };
};

pub const ExecutionResizeQuery = struct {
    height: i64,
    width: i64,

    pub const query = .{
        .height = .{ .format = .plain, .name = "h" },
        .width = .{ .format = .plain, .name = "w" },
    };
};

pub const ImageAttestationsQuery = struct {
    platform: ?[]const model.OCIPlatform = null,
    predicate_types: ?[]const []const u8 = null,
    statement: ?bool = null,

    pub const query = .{
        .platform = .{ .format = .json_repeated, .name = "platform" },
        .predicate_types = .{ .format = .repeated, .name = "type" },
        .statement = .{ .format = .plain, .name = "statement" },
    };
};

pub const ImageBuildQuery = struct {
    build_arguments: ?[]const EntryType(?[]const u8) = null,
    cache_from: ?[]const []const u8 = null,
    cpu_period: ?i64 = null,
    cpu_quota: ?i64 = null,
    cpu_shares: ?i64 = null,
    cpuset_cpus: ?[]const u8 = null,
    dockerfile: ?[]const u8 = null,
    extra_hosts: ?[]const u8 = null,
    force_remove: ?bool = null,
    labels: ?[]const EntryType([]const u8) = null,
    memory: ?i64 = null,
    memory_swap: ?i64 = null,
    network_mode: ?[]const u8 = null,
    no_cache: ?bool = null,
    outputs: ?Raw = null,
    platform: ?[]const u8 = null,
    pull: ?[]const u8 = null,
    quiet: ?bool = null,
    remote: ?[]const u8 = null,
    remove: ?bool = null,
    shared_memory_size: ?i64 = null,
    squash: ?bool = null,
    tag: ?[]const u8 = null,
    target: ?[]const u8 = null,
    version: ?[]const u8 = null,

    pub const query = .{
        .build_arguments = .{ .format = .json, .name = "buildargs" },
        .cache_from = .{ .format = .json, .name = "cachefrom" },
        .cpu_period = .{ .format = .plain, .name = "cpuperiod" },
        .cpu_quota = .{ .format = .plain, .name = "cpuquota" },
        .cpu_shares = .{ .format = .plain, .name = "cpushares" },
        .cpuset_cpus = .{ .format = .plain, .name = "cpusetcpus" },
        .dockerfile = .{ .format = .plain, .name = "dockerfile" },
        .extra_hosts = .{ .format = .plain, .name = "extrahosts" },
        .force_remove = .{ .format = .plain, .name = "forcerm" },
        .labels = .{ .format = .json, .name = "labels" },
        .memory = .{ .format = .plain, .name = "memory" },
        .memory_swap = .{ .format = .plain, .name = "memswap" },
        .network_mode = .{ .format = .plain, .name = "networkmode" },
        .no_cache = .{ .format = .plain, .name = "nocache" },
        .outputs = .{ .format = .json, .name = "outputs" },
        .platform = .{ .format = .plain, .name = "platform" },
        .pull = .{ .format = .plain, .name = "pull" },
        .quiet = .{ .format = .plain, .name = "q" },
        .remote = .{ .format = .plain, .name = "remote" },
        .remove = .{ .format = .plain, .name = "rm" },
        .shared_memory_size = .{ .format = .plain, .name = "shmsize" },
        .squash = .{ .format = .plain, .name = "squash" },
        .tag = .{ .format = .plain, .name = "t" },
        .target = .{ .format = .plain, .name = "target" },
        .version = .{ .format = .plain, .name = "version" },
    };
};

pub const ImageCommitQuery = struct {
    author: ?[]const u8 = null,
    changes: ?[]const u8 = null,
    comment: ?[]const u8 = null,
    container: ?[]const u8 = null,
    pause: ?bool = null,
    repository: ?[]const u8 = null,
    tag: ?[]const u8 = null,

    pub const query = .{
        .author = .{ .format = .plain, .name = "author" },
        .changes = .{ .format = .plain, .name = "changes" },
        .comment = .{ .format = .plain, .name = "comment" },
        .container = .{ .format = .plain, .name = "container" },
        .pause = .{ .format = .plain, .name = "pause" },
        .repository = .{ .format = .plain, .name = "repo" },
        .tag = .{ .format = .plain, .name = "tag" },
    };
};

pub const ImageCreateQuery = struct {
    changes: ?[]const []const u8 = null,
    from_image: ?[]const u8 = null,
    from_source: ?[]const u8 = null,
    message: ?[]const u8 = null,
    platform: ?[]const u8 = null,
    repository: ?[]const u8 = null,
    tag: ?[]const u8 = null,

    pub const query = .{
        .changes = .{ .format = .repeated, .name = "changes" },
        .from_image = .{ .format = .plain, .name = "fromImage" },
        .from_source = .{ .format = .plain, .name = "fromSrc" },
        .message = .{ .format = .plain, .name = "message" },
        .platform = .{ .format = .plain, .name = "platform" },
        .repository = .{ .format = .plain, .name = "repo" },
        .tag = .{ .format = .plain, .name = "tag" },
    };
};

pub const ImageDeleteQuery = struct {
    force: ?bool = null,
    no_prune: ?bool = null,
    platforms: ?[]const model.OCIPlatform = null,

    pub const query = .{
        .force = .{ .format = .plain, .name = "force" },
        .no_prune = .{ .format = .plain, .name = "noprune" },
        .platforms = .{ .format = .json_repeated, .name = "platforms" },
    };
};

pub const ImageGetQuery = struct {
    platform: ?[]const model.OCIPlatform = null,

    pub const query = .{ .platform = .{ .format = .json_repeated, .name = "platform" } };
};

pub const ImageGetAllQuery = struct {
    names: ?[]const []const u8 = null,
    platform: ?[]const model.OCIPlatform = null,

    pub const query = .{
        .names = .{ .format = .repeated, .name = "names" },
        .platform = .{ .format = .json_repeated, .name = "platform" },
    };
};

pub const ImageHistoryQuery = struct {
    platform: ?model.OCIPlatform = null,

    pub const query = .{ .platform = .{ .format = .json, .name = "platform" } };
};

pub const ImageInspectQuery = struct {
    manifests: ?bool = null,
    platform: ?model.OCIPlatform = null,

    pub const query = .{
        .manifests = .{ .format = .plain, .name = "manifests" },
        .platform = .{ .format = .json, .name = "platform" },
    };
};

pub const ImageListQuery = struct {
    all: ?bool = null,
    digests: ?bool = null,
    filters: ?[]const EntryType([]const []const u8) = null,
    identity: ?bool = null,
    manifests: ?bool = null,
    shared_size: ?bool = null,

    pub const query = .{
        .all = .{ .format = .plain, .name = "all" },
        .digests = .{ .format = .plain, .name = "digests" },
        .filters = .{ .format = .json, .name = "filters" },
        .identity = .{ .format = .plain, .name = "identity" },
        .manifests = .{ .format = .plain, .name = "manifests" },
        .shared_size = .{ .format = .plain, .name = "shared-size" },
    };
};

pub const ImageLoadQuery = struct {
    platform: ?[]const model.OCIPlatform = null,
    quiet: ?bool = null,

    pub const query = .{
        .platform = .{ .format = .json_repeated, .name = "platform" },
        .quiet = .{ .format = .plain, .name = "quiet" },
    };
};

pub const ImagePruneQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const ImagePushQuery = struct {
    platform: ?model.OCIPlatform = null,
    tag: ?[]const u8 = null,

    pub const query = .{
        .platform = .{ .format = .json, .name = "platform" },
        .tag = .{ .format = .plain, .name = "tag" },
    };
};

pub const ImageSearchQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,
    limit: ?i64 = null,
    term: []const u8,

    pub const query = .{
        .filters = .{ .format = .json, .name = "filters" },
        .limit = .{ .format = .plain, .name = "limit" },
        .term = .{ .format = .plain, .name = "term" },
    };
};

pub const ImageTagQuery = struct {
    repository: ?[]const u8 = null,
    tag: ?[]const u8 = null,

    pub const query = .{
        .repository = .{ .format = .plain, .name = "repo" },
        .tag = .{ .format = .plain, .name = "tag" },
    };
};

pub const NetworkInspectQuery = struct {
    scope: ?[]const u8 = null,
    verbose: ?bool = null,

    pub const query = .{
        .scope = .{ .format = .plain, .name = "scope" },
        .verbose = .{ .format = .plain, .name = "verbose" },
    };
};

pub const NetworkListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const NetworkPruneQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const NodeDeleteQuery = struct {
    force: ?bool = null,

    pub const query = .{ .force = .{ .format = .plain, .name = "force" } };
};

pub const NodeListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const NodeUpdateQuery = struct {
    version: i64,

    pub const query = .{ .version = .{ .format = .plain, .name = "version" } };
};

pub const PluginCreateQuery = struct {
    name: []const u8,

    pub const query = .{ .name = .{ .format = .plain, .name = "name" } };
};

pub const PluginDeleteQuery = struct {
    force: ?bool = null,

    pub const query = .{ .force = .{ .format = .plain, .name = "force" } };
};

pub const PluginDisableQuery = struct {
    force: ?bool = null,

    pub const query = .{ .force = .{ .format = .plain, .name = "force" } };
};

pub const PluginEnableQuery = struct {
    timeout: ?i64 = null,

    pub const query = .{ .timeout = .{ .format = .plain, .name = "timeout" } };
};

pub const PluginListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const PluginPrivilegesGetQuery = struct {
    remote: []const u8,

    pub const query = .{ .remote = .{ .format = .plain, .name = "remote" } };
};

pub const PluginPullQuery = struct {
    name: ?[]const u8 = null,
    remote: []const u8,

    pub const query = .{
        .name = .{ .format = .plain, .name = "name" },
        .remote = .{ .format = .plain, .name = "remote" },
    };
};

pub const PluginUpgradeQuery = struct {
    remote: []const u8,

    pub const query = .{ .remote = .{ .format = .plain, .name = "remote" } };
};

pub const SecretListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const SecretUpdateQuery = struct {
    version: i64,

    pub const query = .{ .version = .{ .format = .plain, .name = "version" } };
};

pub const ServiceInspectQuery = struct {
    insert_defaults: ?bool = null,

    pub const query = .{ .insert_defaults = .{ .format = .plain, .name = "insertDefaults" } };
};

pub const ServiceListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,
    status: ?bool = null,

    pub const query = .{
        .filters = .{ .format = .json, .name = "filters" },
        .status = .{ .format = .plain, .name = "status" },
    };
};

pub const ServiceLogsQuery = struct {
    details: ?bool = null,
    follow: ?bool = null,
    since: ?i64 = null,
    stderr: ?bool = null,
    stdout: ?bool = null,
    tail: ?[]const u8 = null,
    timestamps: ?bool = null,

    pub const query = .{
        .details = .{ .format = .plain, .name = "details" },
        .follow = .{ .format = .plain, .name = "follow" },
        .since = .{ .format = .plain, .name = "since" },
        .stderr = .{ .format = .plain, .name = "stderr" },
        .stdout = .{ .format = .plain, .name = "stdout" },
        .tail = .{ .format = .plain, .name = "tail" },
        .timestamps = .{ .format = .plain, .name = "timestamps" },
    };
};

pub const ServiceUpdateQuery = struct {
    registry_authentication_from: ?[]const u8 = null,
    rollback: ?[]const u8 = null,
    version: i64,

    pub const query = .{
        .registry_authentication_from = .{ .format = .plain, .name = "registryAuthFrom" },
        .rollback = .{ .format = .plain, .name = "rollback" },
        .version = .{ .format = .plain, .name = "version" },
    };
};

pub const SwarmLeaveQuery = struct {
    force: ?bool = null,

    pub const query = .{ .force = .{ .format = .plain, .name = "force" } };
};

pub const SwarmUpdateQuery = struct {
    rotate_manager_token: ?bool = null,
    rotate_manager_unlock_key: ?bool = null,
    rotate_worker_token: ?bool = null,
    version: i64,

    pub const query = .{
        .rotate_manager_token = .{ .format = .plain, .name = "rotateManagerToken" },
        .rotate_manager_unlock_key = .{ .format = .plain, .name = "rotateManagerUnlockKey" },
        .rotate_worker_token = .{ .format = .plain, .name = "rotateWorkerToken" },
        .version = .{ .format = .plain, .name = "version" },
    };
};

pub const SystemDataUsageQuery = struct {
    object_types: ?[]const []const u8 = null,
    verbose: ?bool = null,

    pub const query = .{
        .object_types = .{ .format = .repeated, .name = "type" },
        .verbose = .{ .format = .plain, .name = "verbose" },
    };
};

pub const SystemEventsQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,
    since: ?[]const u8 = null,
    until: ?[]const u8 = null,

    pub const query = .{
        .filters = .{ .format = .json, .name = "filters" },
        .since = .{ .format = .plain, .name = "since" },
        .until = .{ .format = .plain, .name = "until" },
    };
};

pub const TaskListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const TaskLogsQuery = struct {
    details: ?bool = null,
    follow: ?bool = null,
    since: ?i64 = null,
    stderr: ?bool = null,
    stdout: ?bool = null,
    tail: ?[]const u8 = null,
    timestamps: ?bool = null,

    pub const query = .{
        .details = .{ .format = .plain, .name = "details" },
        .follow = .{ .format = .plain, .name = "follow" },
        .since = .{ .format = .plain, .name = "since" },
        .stderr = .{ .format = .plain, .name = "stderr" },
        .stdout = .{ .format = .plain, .name = "stdout" },
        .tail = .{ .format = .plain, .name = "tail" },
        .timestamps = .{ .format = .plain, .name = "timestamps" },
    };
};

pub const VolumeDeleteQuery = struct {
    force: ?bool = null,

    pub const query = .{ .force = .{ .format = .plain, .name = "force" } };
};

pub const VolumeListQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const VolumePruneQuery = struct {
    filters: ?[]const EntryType([]const []const u8) = null,

    pub const query = .{ .filters = .{ .format = .json, .name = "filters" } };
};

pub const VolumeUpdateQuery = struct {
    version: i64,

    pub const query = .{ .version = .{ .format = .plain, .name = "version" } };
};

pub fn build_prune(
    client: *Client,
    query: *const BuildPruneQuery,
    result: *model.BuildPruneResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/build/prune", &.{});
    try client.request_query(BuildPruneQuery, query);
    try client.request_send_empty();

    try client.response_json(model.BuildPruneResponse, result);

    assert(client.phase == .idle);
}

pub fn config_create(
    client: *Client,
    body: *const model.ConfigCreateBody,
    result: *model.IDResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/configs/create", &.{});
    try client.request_send_json(model.ConfigCreateBody, body);

    try client.response_json(model.IDResponse, result);

    assert(client.phase == .idle);
}

pub fn config_delete(client: *Client, id: []const u8) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.delete, "/configs/{id}", &.{id});
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn config_inspect(client: *Client, id: []const u8, result: *model.Config) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/configs/{id}", &.{id});
    try client.request_send_empty();

    try client.response_json(model.Config, result);

    assert(client.phase == .idle);
}

pub fn config_list(
    client: *Client,
    query: *const ConfigListQuery,
    result: *[]const model.Config,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/configs", &.{});
    try client.request_query(ConfigListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Config, result);

    assert(client.phase == .idle);
}

pub fn config_update(
    client: *Client,
    id: []const u8,
    query: *const ConfigUpdateQuery,
    body: *const model.ConfigSpec,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/configs/{id}/update", &.{id});
    try client.request_query(ConfigUpdateQuery, query);
    try client.request_send_json(model.ConfigSpec, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_archive(
    client: *Client,
    id: []const u8,
    query: *const ContainerArchiveQuery,
) Error!ByteStream {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/archive", &.{id});
    try client.request_query(ContainerArchiveQuery, query);
    try client.request_send_empty();

    const result = try client.response_bytes();

    assert(client.phase == .streaming);

    return result;
}

pub fn container_archive_information(
    client: *Client,
    id: []const u8,
    query: *const ContainerArchiveInformationQuery,
    result: *client_module.PathStat,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.head, "/containers/{id}/archive", &.{id});
    try client.request_query(ContainerArchiveInformationQuery, query);
    try client.request_send_empty();

    try client.response_path_stat(result);

    assert(client.phase == .idle);
}

pub fn container_archive_put(
    client: *Client,
    id: []const u8,
    query: *const ContainerArchivePutQuery,
    upload: *const Upload,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.put, "/containers/{id}/archive", &.{id});
    try client.request_query(ContainerArchivePutQuery, query);
    try client.request_send_upload(upload);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_attach(
    client: *Client,
    id: []const u8,
    query: *const ContainerAttachQuery,
) Error!Hijack {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/attach", &.{id});
    try client.request_query(ContainerAttachQuery, query);
    try client.request_upgrade(.tcp);
    try client.request_send_empty();

    const result = try client.response_hijack();

    assert(client.phase == .hijacked);

    return result;
}

pub fn container_attach_websocket(
    client: *Client,
    id: []const u8,
    query: *const ContainerAttachWebsocketQuery,
) Error!WebSocket {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/attach/ws", &.{id});
    try client.request_query(ContainerAttachWebsocketQuery, query);
    try client.request_websocket();
    try client.request_send_empty();

    const result = try client.response_websocket();

    assert(client.phase == .hijacked);

    return result;
}

pub fn container_changes(
    client: *Client,
    id: []const u8,
    result: *[]const model.FilesystemChange,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/changes", &.{id});
    try client.request_send_empty();

    try client.response_json([]const model.FilesystemChange, result);

    assert(client.phase == .idle);
}

pub fn container_create(
    client: *Client,
    query: *const ContainerCreateQuery,
    body: *const model.ContainerCreateBody,
    result: *model.ContainerCreateResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/containers/create", &.{});
    try client.request_query(ContainerCreateQuery, query);
    try client.request_send_json(model.ContainerCreateBody, body);

    try client.response_json(model.ContainerCreateResponse, result);

    assert(client.phase == .idle);
}

pub fn container_delete(
    client: *Client,
    id: []const u8,
    query: *const ContainerDeleteQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.delete, "/containers/{id}", &.{id});
    try client.request_query(ContainerDeleteQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_export(client: *Client, id: []const u8) Error!ByteStream {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/export", &.{id});
    try client.request_send_empty();

    const result = try client.response_bytes();

    assert(client.phase == .streaming);

    return result;
}

pub fn container_inspect(
    client: *Client,
    id: []const u8,
    query: *const ContainerInspectQuery,
    result: *model.ContainerInspectResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/json", &.{id});
    try client.request_query(ContainerInspectQuery, query);
    try client.request_send_empty();

    try client.response_json(model.ContainerInspectResponse, result);

    assert(client.phase == .idle);
}

pub fn container_kill(
    client: *Client,
    id: []const u8,
    query: *const ContainerKillQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/kill", &.{id});
    try client.request_query(ContainerKillQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_list(
    client: *Client,
    query: *const ContainerListQuery,
    result: *[]const model.ContainerSummary,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/containers/json", &.{});
    try client.request_query(ContainerListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.ContainerSummary, result);

    assert(client.phase == .idle);
}

pub fn container_logs(
    client: *Client,
    id: []const u8,
    query: *const ContainerLogsQuery,
) Error!FrameStream {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/logs", &.{id});
    try client.request_query(ContainerLogsQuery, query);
    try client.request_send_empty();

    const result = try client.response_frames();

    assert(client.phase == .streaming);

    return result;
}

pub fn container_pause(client: *Client, id: []const u8) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/pause", &.{id});
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_prune(
    client: *Client,
    query: *const ContainerPruneQuery,
    result: *model.ContainerPruneResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/containers/prune", &.{});
    try client.request_query(ContainerPruneQuery, query);
    try client.request_send_empty();

    try client.response_json(model.ContainerPruneResponse, result);

    assert(client.phase == .idle);
}

pub fn container_rename(
    client: *Client,
    id: []const u8,
    query: *const ContainerRenameQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/rename", &.{id});
    try client.request_query(ContainerRenameQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_resize(
    client: *Client,
    id: []const u8,
    query: *const ContainerResizeQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/resize", &.{id});
    try client.request_query(ContainerResizeQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_restart(
    client: *Client,
    id: []const u8,
    query: *const ContainerRestartQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/restart", &.{id});
    try client.request_query(ContainerRestartQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_start(
    client: *Client,
    id: []const u8,
    query: *const ContainerStartQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/start", &.{id});
    try client.request_query(ContainerStartQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_statistics(
    client: *Client,
    id: []const u8,
    query: *const ContainerStatisticsQuery,
) Error!MessageStreamType(model.ContainerStatsResponse) {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/stats", &.{id});
    try client.request_query(ContainerStatisticsQuery, query);
    try client.request_send_empty();

    const result = try client.response_messages(model.ContainerStatsResponse);

    assert(client.phase == .streaming);

    return result;
}

pub fn container_stop(
    client: *Client,
    id: []const u8,
    query: *const ContainerStopQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/stop", &.{id});
    try client.request_query(ContainerStopQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_top(
    client: *Client,
    id: []const u8,
    query: *const ContainerTopQuery,
    result: *model.ContainerTopResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/containers/{id}/top", &.{id});
    try client.request_query(ContainerTopQuery, query);
    try client.request_send_empty();

    try client.response_json(model.ContainerTopResponse, result);

    assert(client.phase == .idle);
}

pub fn container_unpause(client: *Client, id: []const u8) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/unpause", &.{id});
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn container_update(
    client: *Client,
    id: []const u8,
    body: *const model.ContainerUpdateBody,
    result: *model.ContainerUpdateResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/update", &.{id});
    try client.request_send_json(model.ContainerUpdateBody, body);

    try client.response_json(model.ContainerUpdateResponse, result);

    assert(client.phase == .idle);
}

pub fn container_wait(
    client: *Client,
    id: []const u8,
    query: *const ContainerWaitQuery,
    result: *model.ContainerWaitResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/wait", &.{id});
    try client.request_query(ContainerWaitQuery, query);
    try client.request_send_empty();

    try client.response_json(model.ContainerWaitResponse, result);

    assert(client.phase == .idle);
}

pub fn distribution_inspect(
    client: *Client,
    name: []const u8,
    result: *model.DistributionInspect,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/distribution/{name}/json", &.{name});
    try client.request_send_empty();

    try client.response_json(model.DistributionInspect, result);

    assert(client.phase == .idle);
}

pub fn execution_create(
    client: *Client,
    id: []const u8,
    body: *const model.ExecConfig,
    result: *model.IDResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/containers/{id}/exec", &.{id});
    try client.request_send_json(model.ExecConfig, body);

    try client.response_json(model.IDResponse, result);

    assert(client.phase == .idle);
}

pub fn execution_inspect(
    client: *Client,
    id: []const u8,
    result: *model.ExecInspectResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/exec/{id}/json", &.{id});
    try client.request_send_empty();

    try client.response_json(model.ExecInspectResponse, result);

    assert(client.phase == .idle);
}

pub fn execution_resize(
    client: *Client,
    id: []const u8,
    query: *const ExecutionResizeQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/exec/{id}/resize", &.{id});
    try client.request_query(ExecutionResizeQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn execution_start(
    client: *Client,
    id: []const u8,
    body: *const model.ExecStartConfig,
) Error!Hijack {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/exec/{id}/start", &.{id});
    try client.request_upgrade(.tcp);
    try client.request_send_json(model.ExecStartConfig, body);

    const result = try client.response_hijack();

    assert(client.phase == .hijacked);

    return result;
}

pub fn image_attestations(
    client: *Client,
    name: []const u8,
    query: *const ImageAttestationsQuery,
    result: *[]const model.AttestationStatement,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/images/{name}/attestations", &.{name});
    try client.request_query(ImageAttestationsQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.AttestationStatement, result);

    assert(client.phase == .idle);
}

pub fn image_build(
    client: *Client,
    query: *const ImageBuildQuery,
    registry_configuration: []const EntryType(model.AuthConfig),
    upload: *const Upload,
) Error!MessageStreamType(model.BuildInfo) {
    assert(client.phase == .idle);
    assert(registry_configuration.len <= client_module.registry_configuration_count_max);

    try client.request_open(.post, "/build", &.{});
    try client.request_query(ImageBuildQuery, query);
    try client.request_registry_configuration(registry_configuration);
    try client.request_send_upload(upload);

    const result = try client.response_messages(model.BuildInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn image_commit(
    client: *Client,
    query: *const ImageCommitQuery,
    body: *const model.ContainerConfig,
    result: *model.IDResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/commit", &.{});
    try client.request_query(ImageCommitQuery, query);
    try client.request_send_json(model.ContainerConfig, body);

    try client.response_json(model.IDResponse, result);

    assert(client.phase == .idle);
}

pub fn image_create(
    client: *Client,
    query: *const ImageCreateQuery,
    authentication: *const model.AuthConfig,
    upload: *const Upload,
) Error!MessageStreamType(model.CreateImageInfo) {
    assert(client.phase == .idle);

    try client.request_open(.post, "/images/create", &.{});
    try client.request_query(ImageCreateQuery, query);
    try client.request_authentication(authentication);
    try client.request_send_upload(upload);

    const result = try client.response_messages(model.CreateImageInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn image_delete(
    client: *Client,
    name: []const u8,
    query: *const ImageDeleteQuery,
    result: *[]const model.ImageDeleteResponseItem,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.delete, "/images/{name}", &.{name});
    try client.request_query(ImageDeleteQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.ImageDeleteResponseItem, result);

    assert(client.phase == .idle);
}

pub fn image_get(client: *Client, name: []const u8, query: *const ImageGetQuery) Error!ByteStream {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/images/{name}/get", &.{name});
    try client.request_query(ImageGetQuery, query);
    try client.request_send_empty();

    const result = try client.response_bytes();

    assert(client.phase == .streaming);

    return result;
}

pub fn image_get_all(client: *Client, query: *const ImageGetAllQuery) Error!ByteStream {
    assert(client.phase == .idle);

    try client.request_open(.get, "/images/get", &.{});
    try client.request_query(ImageGetAllQuery, query);
    try client.request_send_empty();

    const result = try client.response_bytes();

    assert(client.phase == .streaming);

    return result;
}

pub fn image_history(
    client: *Client,
    name: []const u8,
    query: *const ImageHistoryQuery,
    result: *[]const model.ImageHistoryResponseItem,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/images/{name}/history", &.{name});
    try client.request_query(ImageHistoryQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.ImageHistoryResponseItem, result);

    assert(client.phase == .idle);
}

pub fn image_inspect(
    client: *Client,
    name: []const u8,
    query: *const ImageInspectQuery,
    result: *model.ImageInspect,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/images/{name}/json", &.{name});
    try client.request_query(ImageInspectQuery, query);
    try client.request_send_empty();

    try client.response_json(model.ImageInspect, result);

    assert(client.phase == .idle);
}

pub fn image_list(
    client: *Client,
    query: *const ImageListQuery,
    result: *[]const model.ImageSummary,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/images/json", &.{});
    try client.request_query(ImageListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.ImageSummary, result);

    assert(client.phase == .idle);
}

pub fn image_load(
    client: *Client,
    query: *const ImageLoadQuery,
    upload: *const Upload,
) Error!MessageStreamType(model.BuildInfo) {
    assert(client.phase == .idle);

    try client.request_open(.post, "/images/load", &.{});
    try client.request_query(ImageLoadQuery, query);
    try client.request_send_upload(upload);

    const result = try client.response_messages(model.BuildInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn image_prune(
    client: *Client,
    query: *const ImagePruneQuery,
    result: *model.ImagePruneResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/images/prune", &.{});
    try client.request_query(ImagePruneQuery, query);
    try client.request_send_empty();

    try client.response_json(model.ImagePruneResponse, result);

    assert(client.phase == .idle);
}

pub fn image_push(
    client: *Client,
    name: []const u8,
    query: *const ImagePushQuery,
    authentication: *const model.AuthConfig,
) Error!MessageStreamType(model.PushImageInfo) {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/images/{name}/push", &.{name});
    try client.request_query(ImagePushQuery, query);
    try client.request_authentication(authentication);
    try client.request_send_empty();

    const result = try client.response_messages(model.PushImageInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn image_search(
    client: *Client,
    query: *const ImageSearchQuery,
    result: *[]const model.ImageSearchResponseItem,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/images/search", &.{});
    try client.request_query(ImageSearchQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.ImageSearchResponseItem, result);

    assert(client.phase == .idle);
}

pub fn image_tag(client: *Client, name: []const u8, query: *const ImageTagQuery) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/images/{name}/tag", &.{name});
    try client.request_query(ImageTagQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn network_connect(
    client: *Client,
    id: []const u8,
    body: *const model.NetworkConnectRequest,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/networks/{id}/connect", &.{id});
    try client.request_send_json(model.NetworkConnectRequest, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn network_create(
    client: *Client,
    body: *const model.NetworkCreateRequest,
    result: *model.NetworkCreateResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/networks/create", &.{});
    try client.request_send_json(model.NetworkCreateRequest, body);

    try client.response_json(model.NetworkCreateResponse, result);

    assert(client.phase == .idle);
}

pub fn network_delete(client: *Client, id: []const u8) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.delete, "/networks/{id}", &.{id});
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn network_disconnect(
    client: *Client,
    id: []const u8,
    body: *const model.NetworkDisconnectRequest,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/networks/{id}/disconnect", &.{id});
    try client.request_send_json(model.NetworkDisconnectRequest, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn network_inspect(
    client: *Client,
    id: []const u8,
    query: *const NetworkInspectQuery,
    result: *model.NetworkInspect,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/networks/{id}", &.{id});
    try client.request_query(NetworkInspectQuery, query);
    try client.request_send_empty();

    try client.response_json(model.NetworkInspect, result);

    assert(client.phase == .idle);
}

pub fn network_list(
    client: *Client,
    query: *const NetworkListQuery,
    result: *[]const model.Network,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/networks", &.{});
    try client.request_query(NetworkListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Network, result);

    assert(client.phase == .idle);
}

pub fn network_prune(
    client: *Client,
    query: *const NetworkPruneQuery,
    result: *model.NetworkPruneResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/networks/prune", &.{});
    try client.request_query(NetworkPruneQuery, query);
    try client.request_send_empty();

    try client.response_json(model.NetworkPruneResponse, result);

    assert(client.phase == .idle);
}

pub fn node_delete(client: *Client, id: []const u8, query: *const NodeDeleteQuery) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.delete, "/nodes/{id}", &.{id});
    try client.request_query(NodeDeleteQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn node_inspect(client: *Client, id: []const u8, result: *model.Node) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/nodes/{id}", &.{id});
    try client.request_send_empty();

    try client.response_json(model.Node, result);

    assert(client.phase == .idle);
}

pub fn node_list(
    client: *Client,
    query: *const NodeListQuery,
    result: *[]const model.Node,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/nodes", &.{});
    try client.request_query(NodeListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Node, result);

    assert(client.phase == .idle);
}

pub fn node_update(
    client: *Client,
    id: []const u8,
    query: *const NodeUpdateQuery,
    body: *const model.NodeSpec,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/nodes/{id}/update", &.{id});
    try client.request_query(NodeUpdateQuery, query);
    try client.request_send_json(model.NodeSpec, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn plugin_create(
    client: *Client,
    query: *const PluginCreateQuery,
    upload: *const Upload,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/plugins/create", &.{});
    try client.request_query(PluginCreateQuery, query);
    try client.request_send_upload(upload);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn plugin_delete(
    client: *Client,
    name: []const u8,
    query: *const PluginDeleteQuery,
    result: *model.Plugin,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.delete, "/plugins/{name}", &.{name});
    try client.request_query(PluginDeleteQuery, query);
    try client.request_send_empty();

    try client.response_json(model.Plugin, result);

    assert(client.phase == .idle);
}

pub fn plugin_disable(
    client: *Client,
    name: []const u8,
    query: *const PluginDisableQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/plugins/{name}/disable", &.{name});
    try client.request_query(PluginDisableQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn plugin_enable(
    client: *Client,
    name: []const u8,
    query: *const PluginEnableQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/plugins/{name}/enable", &.{name});
    try client.request_query(PluginEnableQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn plugin_inspect(client: *Client, name: []const u8, result: *model.Plugin) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/plugins/{name}/json", &.{name});
    try client.request_send_empty();

    try client.response_json(model.Plugin, result);

    assert(client.phase == .idle);
}

pub fn plugin_list(
    client: *Client,
    query: *const PluginListQuery,
    result: *[]const model.Plugin,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/plugins", &.{});
    try client.request_query(PluginListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Plugin, result);

    assert(client.phase == .idle);
}

pub fn plugin_privileges_get(
    client: *Client,
    query: *const PluginPrivilegesGetQuery,
    result: *[]const model.PluginPrivilege,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/plugins/privileges", &.{});
    try client.request_query(PluginPrivilegesGetQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.PluginPrivilege, result);

    assert(client.phase == .idle);
}

pub fn plugin_pull(
    client: *Client,
    query: *const PluginPullQuery,
    authentication: *const model.AuthConfig,
    body: *const []const model.PluginPrivilege,
) Error!MessageStreamType(model.CreateImageInfo) {
    assert(client.phase == .idle);

    try client.request_open(.post, "/plugins/pull", &.{});
    try client.request_query(PluginPullQuery, query);
    try client.request_authentication(authentication);
    try client.request_send_json([]const model.PluginPrivilege, body);

    const result = try client.response_messages(model.CreateImageInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn plugin_push(client: *Client, name: []const u8) Error!MessageStreamType(model.PushImageInfo) {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/plugins/{name}/push", &.{name});
    try client.request_send_empty();

    const result = try client.response_messages(model.PushImageInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn plugin_set(client: *Client, name: []const u8, body: *const []const []const u8) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/plugins/{name}/set", &.{name});
    try client.request_send_json([]const []const u8, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn plugin_upgrade(
    client: *Client,
    name: []const u8,
    query: *const PluginUpgradeQuery,
    authentication: *const model.AuthConfig,
    body: *const []const model.PluginPrivilege,
) Error!MessageStreamType(model.CreateImageInfo) {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.post, "/plugins/{name}/upgrade", &.{name});
    try client.request_query(PluginUpgradeQuery, query);
    try client.request_authentication(authentication);
    try client.request_send_json([]const model.PluginPrivilege, body);

    const result = try client.response_messages(model.CreateImageInfo);

    assert(client.phase == .streaming);

    return result;
}

pub fn secret_create(
    client: *Client,
    body: *const model.SecretCreateBody,
    result: *model.IDResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/secrets/create", &.{});
    try client.request_send_json(model.SecretCreateBody, body);

    try client.response_json(model.IDResponse, result);

    assert(client.phase == .idle);
}

pub fn secret_delete(client: *Client, id: []const u8) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.delete, "/secrets/{id}", &.{id});
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn secret_inspect(client: *Client, id: []const u8, result: *model.Secret) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/secrets/{id}", &.{id});
    try client.request_send_empty();

    try client.response_json(model.Secret, result);

    assert(client.phase == .idle);
}

pub fn secret_list(
    client: *Client,
    query: *const SecretListQuery,
    result: *[]const model.Secret,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/secrets", &.{});
    try client.request_query(SecretListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Secret, result);

    assert(client.phase == .idle);
}

pub fn secret_update(
    client: *Client,
    id: []const u8,
    query: *const SecretUpdateQuery,
    body: *const model.SecretSpec,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/secrets/{id}/update", &.{id});
    try client.request_query(SecretUpdateQuery, query);
    try client.request_send_json(model.SecretSpec, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn service_create(
    client: *Client,
    authentication: *const model.AuthConfig,
    body: *const model.ServiceCreateBody,
    result: *model.ServiceCreateResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/services/create", &.{});
    try client.request_authentication(authentication);
    try client.request_send_json(model.ServiceCreateBody, body);

    try client.response_json(model.ServiceCreateResponse, result);

    assert(client.phase == .idle);
}

pub fn service_delete(client: *Client, id: []const u8) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.delete, "/services/{id}", &.{id});
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn service_inspect(
    client: *Client,
    id: []const u8,
    query: *const ServiceInspectQuery,
    result: *model.Service,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/services/{id}", &.{id});
    try client.request_query(ServiceInspectQuery, query);
    try client.request_send_empty();

    try client.response_json(model.Service, result);

    assert(client.phase == .idle);
}

pub fn service_list(
    client: *Client,
    query: *const ServiceListQuery,
    result: *[]const model.Service,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/services", &.{});
    try client.request_query(ServiceListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Service, result);

    assert(client.phase == .idle);
}

pub fn service_logs(
    client: *Client,
    id: []const u8,
    query: *const ServiceLogsQuery,
) Error!FrameStream {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/services/{id}/logs", &.{id});
    try client.request_query(ServiceLogsQuery, query);
    try client.request_send_empty();

    const result = try client.response_frames();

    assert(client.phase == .streaming);

    return result;
}

pub fn service_update(
    client: *Client,
    id: []const u8,
    query: *const ServiceUpdateQuery,
    authentication: *const model.AuthConfig,
    body: *const model.ServiceUpdateBody,
    result: *model.ServiceUpdateResponse,
) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.post, "/services/{id}/update", &.{id});
    try client.request_query(ServiceUpdateQuery, query);
    try client.request_authentication(authentication);
    try client.request_send_json(model.ServiceUpdateBody, body);

    try client.response_json(model.ServiceUpdateResponse, result);

    assert(client.phase == .idle);
}

pub fn session(client: *Client) Error!Hijack {
    assert(client.phase == .idle);

    try client.request_open(.post, "/session", &.{});
    try client.request_upgrade(.h2c);
    try client.request_send_empty();

    const result = try client.response_hijack();

    assert(client.phase == .hijacked);

    return result;
}

pub fn swarm_initialize(
    client: *Client,
    body: *const model.SwarmInitRequest,
    result: *[]const u8,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/swarm/init", &.{});
    try client.request_send_json(model.SwarmInitRequest, body);

    try client.response_json([]const u8, result);

    assert(client.phase == .idle);
}

pub fn swarm_inspect(client: *Client, result: *model.Swarm) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/swarm", &.{});
    try client.request_send_empty();

    try client.response_json(model.Swarm, result);

    assert(client.phase == .idle);
}

pub fn swarm_join(client: *Client, body: *const model.SwarmJoinRequest) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/swarm/join", &.{});
    try client.request_send_json(model.SwarmJoinRequest, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn swarm_leave(client: *Client, query: *const SwarmLeaveQuery) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/swarm/leave", &.{});
    try client.request_query(SwarmLeaveQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn swarm_unlock(client: *Client, body: *const model.SwarmUnlockRequest) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/swarm/unlock", &.{});
    try client.request_send_json(model.SwarmUnlockRequest, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn swarm_unlock_key(client: *Client, result: *model.UnlockKeyResponse) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/swarm/unlockkey", &.{});
    try client.request_send_empty();

    try client.response_json(model.UnlockKeyResponse, result);

    assert(client.phase == .idle);
}

pub fn swarm_update(
    client: *Client,
    query: *const SwarmUpdateQuery,
    body: *const model.SwarmSpec,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/swarm/update", &.{});
    try client.request_query(SwarmUpdateQuery, query);
    try client.request_send_json(model.SwarmSpec, body);

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn system_authentication(
    client: *Client,
    body: *const model.AuthConfig,
    result: *model.AuthResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/auth", &.{});
    try client.request_send_json(model.AuthConfig, body);

    try client.response_json(model.AuthResponse, result);

    assert(client.phase == .idle);
}

pub fn system_data_usage(
    client: *Client,
    query: *const SystemDataUsageQuery,
    result: *model.SystemDataUsageResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/system/df", &.{});
    try client.request_query(SystemDataUsageQuery, query);
    try client.request_send_empty();

    try client.response_json(model.SystemDataUsageResponse, result);

    assert(client.phase == .idle);
}

pub fn system_events(
    client: *Client,
    query: *const SystemEventsQuery,
) Error!MessageStreamType(model.EventMessage) {
    assert(client.phase == .idle);

    try client.request_open(.get, "/events", &.{});
    try client.request_query(SystemEventsQuery, query);
    try client.request_send_empty();

    const result = try client.response_messages(model.EventMessage);

    assert(client.phase == .streaming);

    return result;
}

pub fn system_information(client: *Client, result: *model.SystemInfo) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/info", &.{});
    try client.request_send_empty();

    try client.response_json(model.SystemInfo, result);

    assert(client.phase == .idle);
}

pub fn system_ping(client: *Client, result: *client_module.Ping) Error!void {
    assert(client.phase == .idle);

    try client.request_open_unversioned(.get, "/_ping");
    try client.request_send_empty();

    try client.response_ping(result);

    assert(client.phase == .idle);
}

pub fn system_ping_head(client: *Client, result: *client_module.Ping) Error!void {
    assert(client.phase == .idle);

    try client.request_open_unversioned(.head, "/_ping");
    try client.request_send_empty();

    try client.response_ping(result);

    assert(client.phase == .idle);
}

pub fn system_version(client: *Client, result: *model.SystemVersion) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/version", &.{});
    try client.request_send_empty();

    try client.response_json(model.SystemVersion, result);

    assert(client.phase == .idle);
}

pub fn task_inspect(client: *Client, id: []const u8, result: *model.Task) Error!void {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/tasks/{id}", &.{id});
    try client.request_send_empty();

    try client.response_json(model.Task, result);

    assert(client.phase == .idle);
}

pub fn task_list(
    client: *Client,
    query: *const TaskListQuery,
    result: *[]const model.Task,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/tasks", &.{});
    try client.request_query(TaskListQuery, query);
    try client.request_send_empty();

    try client.response_json([]const model.Task, result);

    assert(client.phase == .idle);
}

pub fn task_logs(client: *Client, id: []const u8, query: *const TaskLogsQuery) Error!FrameStream {
    assert(client.phase == .idle);
    assert(id.len > 0);

    try client.request_open(.get, "/tasks/{id}/logs", &.{id});
    try client.request_query(TaskLogsQuery, query);
    try client.request_send_empty();

    const result = try client.response_frames();

    assert(client.phase == .streaming);

    return result;
}

pub fn volume_create(
    client: *Client,
    body: *const model.VolumeCreateRequest,
    result: *model.Volume,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/volumes/create", &.{});
    try client.request_send_json(model.VolumeCreateRequest, body);

    try client.response_json(model.Volume, result);

    assert(client.phase == .idle);
}

pub fn volume_delete(
    client: *Client,
    name: []const u8,
    query: *const VolumeDeleteQuery,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.delete, "/volumes/{name}", &.{name});
    try client.request_query(VolumeDeleteQuery, query);
    try client.request_send_empty();

    try client.response_empty();

    assert(client.phase == .idle);
}

pub fn volume_inspect(client: *Client, name: []const u8, result: *model.Volume) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.get, "/volumes/{name}", &.{name});
    try client.request_send_empty();

    try client.response_json(model.Volume, result);

    assert(client.phase == .idle);
}

pub fn volume_list(
    client: *Client,
    query: *const VolumeListQuery,
    result: *model.VolumeListResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.get, "/volumes", &.{});
    try client.request_query(VolumeListQuery, query);
    try client.request_send_empty();

    try client.response_json(model.VolumeListResponse, result);

    assert(client.phase == .idle);
}

pub fn volume_prune(
    client: *Client,
    query: *const VolumePruneQuery,
    result: *model.VolumePruneResponse,
) Error!void {
    assert(client.phase == .idle);

    try client.request_open(.post, "/volumes/prune", &.{});
    try client.request_query(VolumePruneQuery, query);
    try client.request_send_empty();

    try client.response_json(model.VolumePruneResponse, result);

    assert(client.phase == .idle);
}

pub fn volume_update(
    client: *Client,
    name: []const u8,
    query: *const VolumeUpdateQuery,
    body: *const model.VolumeUpdateBody,
) Error!void {
    assert(client.phase == .idle);
    assert(name.len > 0);

    try client.request_open(.put, "/volumes/{name}", &.{name});
    try client.request_query(VolumeUpdateQuery, query);
    try client.request_send_json(model.VolumeUpdateBody, body);

    try client.response_empty();

    assert(client.phase == .idle);
}
