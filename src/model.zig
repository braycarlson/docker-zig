const json_module = @import("json");

const Empty = json_module.Empty;
const EntryType = json_module.EntryType;
const Raw = json_module.Raw;

pub const Address = struct {
    address: ?[]const u8 = null,
    prefix_length: ?i64 = null,

    pub const json = .{ .address = "Addr", .prefix_length = "PrefixLen" };
};

pub const AttestationStatement = struct {
    descriptor: ?OCIDescriptor = null,
    predicate_type: ?[]const u8 = null,
    statement: ?Raw = null,

    pub const json = .{
        .descriptor = "Descriptor",
        .predicate_type = "PredicateType",
        .statement = "Statement",
    };
};

pub const AuthConfig = struct {
    authentication: ?[]const u8 = null,
    email: ?[]const u8 = null,
    identity_token: ?[]const u8 = null,
    password: ?[]const u8 = null,
    registry_token: ?[]const u8 = null,
    server_address: ?[]const u8 = null,
    username: ?[]const u8 = null,

    pub const json = .{
        .authentication = "auth",
        .email = "email",
        .identity_token = "identitytoken",
        .password = "password",
        .registry_token = "registrytoken",
        .server_address = "serveraddress",
        .username = "username",
    };
};

pub const AuthResponse = struct {
    identity_token: ?[]const u8 = null,
    status: ?[]const u8 = null,

    pub const json = .{ .identity_token = "IdentityToken", .status = "Status" };
};

pub const BuildCache = struct {
    created_at: ?[]const u8 = null,
    description: ?[]const u8 = null,
    id: ?[]const u8 = null,
    in_use: ?bool = null,
    kind: ?BuildCacheType = null,
    parents: ?[]const []const u8 = null,
    shared: ?bool = null,
    size: ?i64 = null,
    usage_count: ?i64 = null,
    used_at_last: ?[]const u8 = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .description = "Description",
        .id = "ID",
        .in_use = "InUse",
        .kind = "Type",
        .parents = "Parents",
        .shared = "Shared",
        .size = "Size",
        .usage_count = "UsageCount",
        .used_at_last = "LastUsedAt",
    };
};

pub const BuildCacheDiskUsage = struct {
    active_count: ?i64 = null,
    count_total: ?i64 = null,
    items: ?[]const BuildCache = null,
    reclaimable: ?i64 = null,
    size_total: ?i64 = null,

    pub const json = .{
        .active_count = "ActiveCount",
        .count_total = "TotalCount",
        .items = "Items",
        .reclaimable = "Reclaimable",
        .size_total = "TotalSize",
    };
};

pub const BuildCacheType = enum {
    execution_cachemount,
    frontend,
    internal,
    regular,
    source_git_checkout,
    source_local,
    unrecognized,

    pub const json = .{
        .execution_cachemount = "exec.cachemount",
        .frontend = "frontend",
        .internal = "internal",
        .regular = "regular",
        .source_git_checkout = "source.git.checkout",
        .source_local = "source.local",
    };
};

pub const BuildIdentity = struct {
    created_at: ?[]const u8 = null,
    reference: ?[]const u8 = null,

    pub const json = .{ .created_at = "CreatedAt", .reference = "Ref" };
};

pub const BuildInfo = struct {
    aux: ?ImageID = null,
    error_detail: ?ErrorDetail = null,
    id: ?[]const u8 = null,
    progress_detail: ?ProgressDetail = null,
    status: ?[]const u8 = null,
    stream: ?[]const u8 = null,

    pub const json = .{
        .aux = "aux",
        .error_detail = "errorDetail",
        .id = "id",
        .progress_detail = "progressDetail",
        .status = "status",
        .stream = "stream",
    };
};

pub const BuildPruneResponse = struct {
    caches_deleted: ?[]const []const u8 = null,
    space_reclaimed: ?i64 = null,

    pub const json = .{ .caches_deleted = "CachesDeleted", .space_reclaimed = "SpaceReclaimed" };
};

pub const ClusterInfo = struct {
    created_at: ?[]const u8 = null,
    data_path_port: ?u32 = null,
    default_address_pool: ?[]const []const u8 = null,
    id: ?[]const u8 = null,
    root_rotation_in_progress: ?bool = null,
    specification: ?SwarmSpec = null,
    subnet_size: ?u32 = null,
    tls_information: ?TLSInfo = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .data_path_port = "DataPathPort",
        .default_address_pool = "DefaultAddrPool",
        .id = "ID",
        .root_rotation_in_progress = "RootRotationInProgress",
        .specification = "Spec",
        .subnet_size = "SubnetSize",
        .tls_information = "TLSInfo",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const ClusterVolume = struct {
    created_at: ?[]const u8 = null,
    id: ?[]const u8 = null,
    information: ?ClusterVolumeInfo = null,
    publish_status: ?[]const ClusterVolumePublishStatusItem = null,
    specification: ?ClusterVolumeSpec = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .id = "ID",
        .information = "Info",
        .publish_status = "PublishStatus",
        .specification = "Spec",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const ClusterVolumeInfo = struct {
    accessible_topology: ?[]const Topology = null,
    capacity_bytes: ?i64 = null,
    volume_context: ?[]const EntryType([]const u8) = null,
    volume_id: ?[]const u8 = null,

    pub const json = .{
        .accessible_topology = "AccessibleTopology",
        .capacity_bytes = "CapacityBytes",
        .volume_context = "VolumeContext",
        .volume_id = "VolumeID",
    };
};

pub const ClusterVolumePublishStatusItem = struct {
    node_id: ?[]const u8 = null,
    publish_context: ?[]const EntryType([]const u8) = null,
    state: ?ClusterVolumePublishStatusItemState = null,

    pub const json = .{
        .node_id = "NodeID",
        .publish_context = "PublishContext",
        .state = "State",
    };
};

pub const ClusterVolumePublishStatusItemState = enum {
    pending_controller_unpublish,
    pending_node_unpublish,
    pending_publish,
    published,
    unrecognized,

    pub const json = .{
        .pending_controller_unpublish = "pending-controller-unpublish",
        .pending_node_unpublish = "pending-node-unpublish",
        .pending_publish = "pending-publish",
        .published = "published",
    };
};

pub const ClusterVolumeSpec = struct {
    access_mode: ?ClusterVolumeSpecAccessMode = null,
    group: ?[]const u8 = null,

    pub const json = .{ .access_mode = "AccessMode", .group = "Group" };
};

pub const ClusterVolumeSpecAccessMode = struct {
    accessibility_requirements: ?ClusterVolumeSpecAccessModeAccessibilityRequirements = null,
    availability: ?ClusterVolumeSpecAccessModeAvailability = null,
    capacity_range: ?ClusterVolumeSpecAccessModeCapacityRange = null,
    mount_volume: ?Raw = null,
    scope: ?ClusterVolumeSpecAccessModeScope = null,
    secrets: ?[]const ClusterVolumeSpecAccessModeSecretsItem = null,
    sharing: ?ClusterVolumeSpecAccessModeSharing = null,

    pub const json = .{
        .accessibility_requirements = "AccessibilityRequirements",
        .availability = "Availability",
        .capacity_range = "CapacityRange",
        .mount_volume = "MountVolume",
        .scope = "Scope",
        .secrets = "Secrets",
        .sharing = "Sharing",
    };
};

pub const ClusterVolumeSpecAccessModeAccessibilityRequirements = struct {
    preferred: ?[]const Topology = null,
    requisite: ?[]const Topology = null,

    pub const json = .{ .preferred = "Preferred", .requisite = "Requisite" };
};

pub const ClusterVolumeSpecAccessModeAvailability = enum {
    active,
    drain,
    pause,
    unrecognized,

    pub const json = .{ .active = "active", .drain = "drain", .pause = "pause" };
};

pub const ClusterVolumeSpecAccessModeCapacityRange = struct {
    limit_bytes: ?i64 = null,
    required_bytes: ?i64 = null,

    pub const json = .{ .limit_bytes = "LimitBytes", .required_bytes = "RequiredBytes" };
};

pub const ClusterVolumeSpecAccessModeScope = enum {
    multi,
    single,
    unrecognized,

    pub const json = .{ .multi = "multi", .single = "single" };
};

pub const ClusterVolumeSpecAccessModeSecretsItem = struct {
    key: ?[]const u8 = null,
    secret: ?[]const u8 = null,

    pub const json = .{ .key = "Key", .secret = "Secret" };
};

pub const ClusterVolumeSpecAccessModeSharing = enum {
    all,
    none,
    onewriter,
    readonly,
    unrecognized,

    pub const json = .{
        .all = "all",
        .none = "none",
        .onewriter = "onewriter",
        .readonly = "readonly",
    };
};

pub const Commit = struct {
    id: ?[]const u8 = null,

    pub const json = .{ .id = "ID" };
};

pub const Config = struct {
    created_at: ?[]const u8 = null,
    id: ?[]const u8 = null,
    specification: ?ConfigSpec = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .id = "ID",
        .specification = "Spec",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const ConfigCreateBody = struct {
    data: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    templating: ?Driver = null,

    pub const json = .{
        .data = "Data",
        .labels = "Labels",
        .name = "Name",
        .templating = "Templating",
    };
};

pub const ConfigReference = struct {
    network: ?[]const u8 = null,

    pub const json = .{ .network = "Network" };
};

pub const ConfigSpec = struct {
    data: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    templating: ?Driver = null,

    pub const json = .{
        .data = "Data",
        .labels = "Labels",
        .name = "Name",
        .templating = "Templating",
    };
};

pub const ContainerBlkioStatEntry = struct {
    major: ?u64 = null,
    minor: ?u64 = null,
    operation: ?[]const u8 = null,
    value: ?u64 = null,

    pub const json = .{ .major = "major", .minor = "minor", .operation = "op", .value = "value" };
};

pub const ContainerBlkioStats = struct {
    io_merged_recursive: ?[]const ContainerBlkioStatEntry = null,
    io_queue_recursive: ?[]const ContainerBlkioStatEntry = null,
    io_service_bytes_recursive: ?[]const ContainerBlkioStatEntry = null,
    io_service_time_recursive: ?[]const ContainerBlkioStatEntry = null,
    io_serviced_recursive: ?[]const ContainerBlkioStatEntry = null,
    io_time_recursive: ?[]const ContainerBlkioStatEntry = null,
    io_wait_time_recursive: ?[]const ContainerBlkioStatEntry = null,
    sectors_recursive: ?[]const ContainerBlkioStatEntry = null,

    pub const json = .{
        .io_merged_recursive = "io_merged_recursive",
        .io_queue_recursive = "io_queue_recursive",
        .io_service_bytes_recursive = "io_service_bytes_recursive",
        .io_service_time_recursive = "io_service_time_recursive",
        .io_serviced_recursive = "io_serviced_recursive",
        .io_time_recursive = "io_time_recursive",
        .io_wait_time_recursive = "io_wait_time_recursive",
        .sectors_recursive = "sectors_recursive",
    };
};

pub const ContainerCPUStats = struct {
    cpu_usage: ?ContainerCPUUsage = null,
    online_cpus: ?u32 = null,
    system_cpu_usage: ?u64 = null,
    throttling_data: ?ContainerThrottlingData = null,

    pub const json = .{
        .cpu_usage = "cpu_usage",
        .online_cpus = "online_cpus",
        .system_cpu_usage = "system_cpu_usage",
        .throttling_data = "throttling_data",
    };
};

pub const ContainerCPUUsage = struct {
    percpu_usage: ?[]const u64 = null,
    usage_in_kernelmode: ?u64 = null,
    usage_in_usermode: ?u64 = null,
    usage_total: ?u64 = null,

    pub const json = .{
        .percpu_usage = "percpu_usage",
        .usage_in_kernelmode = "usage_in_kernelmode",
        .usage_in_usermode = "usage_in_usermode",
        .usage_total = "total_usage",
    };
};

pub const ContainerConfig = struct {
    arguments_escaped: ?bool = null,
    attach_stderr: ?bool = null,
    attach_stdin: ?bool = null,
    attach_stdout: ?bool = null,
    command: ?[]const []const u8 = null,
    domain_name: ?[]const u8 = null,
    entrypoint: ?[]const []const u8 = null,
    environment: ?[]const []const u8 = null,
    exposed_ports: ?[]const EntryType(Empty) = null,
    healthcheck: ?HealthConfig = null,
    hostname: ?[]const u8 = null,
    image: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    network_disabled: ?bool = null,
    on_build: ?[]const []const u8 = null,
    open_stdin: ?bool = null,
    shell: ?[]const []const u8 = null,
    stdin_once: ?bool = null,
    stop_signal: ?[]const u8 = null,
    stop_timeout: ?i64 = null,
    tty: ?bool = null,
    user: ?[]const u8 = null,
    volumes: ?[]const EntryType(Empty) = null,
    working_directory: ?[]const u8 = null,

    pub const json = .{
        .arguments_escaped = "ArgsEscaped",
        .attach_stderr = "AttachStderr",
        .attach_stdin = "AttachStdin",
        .attach_stdout = "AttachStdout",
        .command = "Cmd",
        .domain_name = "Domainname",
        .entrypoint = "Entrypoint",
        .environment = "Env",
        .exposed_ports = "ExposedPorts",
        .healthcheck = "Healthcheck",
        .hostname = "Hostname",
        .image = "Image",
        .labels = "Labels",
        .network_disabled = "NetworkDisabled",
        .on_build = "OnBuild",
        .open_stdin = "OpenStdin",
        .shell = "Shell",
        .stdin_once = "StdinOnce",
        .stop_signal = "StopSignal",
        .stop_timeout = "StopTimeout",
        .tty = "Tty",
        .user = "User",
        .volumes = "Volumes",
        .working_directory = "WorkingDir",
    };
};

pub const ContainerCreateBody = struct {
    arguments_escaped: ?bool = null,
    attach_stderr: ?bool = null,
    attach_stdin: ?bool = null,
    attach_stdout: ?bool = null,
    command: ?[]const []const u8 = null,
    domain_name: ?[]const u8 = null,
    entrypoint: ?[]const []const u8 = null,
    environment: ?[]const []const u8 = null,
    exposed_ports: ?[]const EntryType(Empty) = null,
    healthcheck: ?HealthConfig = null,
    host_config: ?HostConfig = null,
    hostname: ?[]const u8 = null,
    image: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    network_disabled: ?bool = null,
    networking_config: ?NetworkingConfig = null,
    on_build: ?[]const []const u8 = null,
    open_stdin: ?bool = null,
    shell: ?[]const []const u8 = null,
    stdin_once: ?bool = null,
    stop_signal: ?[]const u8 = null,
    stop_timeout: ?i64 = null,
    tty: ?bool = null,
    user: ?[]const u8 = null,
    volumes: ?[]const EntryType(Empty) = null,
    working_directory: ?[]const u8 = null,

    pub const json = .{
        .arguments_escaped = "ArgsEscaped",
        .attach_stderr = "AttachStderr",
        .attach_stdin = "AttachStdin",
        .attach_stdout = "AttachStdout",
        .command = "Cmd",
        .domain_name = "Domainname",
        .entrypoint = "Entrypoint",
        .environment = "Env",
        .exposed_ports = "ExposedPorts",
        .healthcheck = "Healthcheck",
        .host_config = "HostConfig",
        .hostname = "Hostname",
        .image = "Image",
        .labels = "Labels",
        .network_disabled = "NetworkDisabled",
        .networking_config = "NetworkingConfig",
        .on_build = "OnBuild",
        .open_stdin = "OpenStdin",
        .shell = "Shell",
        .stdin_once = "StdinOnce",
        .stop_signal = "StopSignal",
        .stop_timeout = "StopTimeout",
        .tty = "Tty",
        .user = "User",
        .volumes = "Volumes",
        .working_directory = "WorkingDir",
    };
};

pub const ContainerCreateResponse = struct {
    id: ?[]const u8 = null,
    warnings: ?[]const []const u8 = null,

    pub const json = .{ .id = "Id", .warnings = "Warnings" };
};

pub const ContainerInspectResponse = struct {
    app_armor_profile: ?[]const u8 = null,
    arguments: ?[]const []const u8 = null,
    config: ?ContainerConfig = null,
    created: ?[]const u8 = null,
    driver: ?[]const u8 = null,
    execution_ids: ?[]const []const u8 = null,
    graph_driver: ?DriverData = null,
    host_config: ?HostConfig = null,
    hostname_path: ?[]const u8 = null,
    hosts_path: ?[]const u8 = null,
    id: ?[]const u8 = null,
    image: ?[]const u8 = null,
    image_manifest_descriptor: ?OCIDescriptor = null,
    log_path: ?[]const u8 = null,
    mount_label: ?[]const u8 = null,
    mounts: ?[]const MountPoint = null,
    name: ?[]const u8 = null,
    network_settings: ?NetworkSettings = null,
    path: ?[]const u8 = null,
    platform: ?[]const u8 = null,
    process_label: ?[]const u8 = null,
    resolver_configuration_path: ?[]const u8 = null,
    restart_count: ?i64 = null,
    size_read_write: ?i64 = null,
    size_root_filesystem: ?i64 = null,
    state: ?ContainerState = null,
    storage: ?Storage = null,

    pub const json = .{
        .app_armor_profile = "AppArmorProfile",
        .arguments = "Args",
        .config = "Config",
        .created = "Created",
        .driver = "Driver",
        .execution_ids = "ExecIDs",
        .graph_driver = "GraphDriver",
        .host_config = "HostConfig",
        .hostname_path = "HostnamePath",
        .hosts_path = "HostsPath",
        .id = "Id",
        .image = "Image",
        .image_manifest_descriptor = "ImageManifestDescriptor",
        .log_path = "LogPath",
        .mount_label = "MountLabel",
        .mounts = "Mounts",
        .name = "Name",
        .network_settings = "NetworkSettings",
        .path = "Path",
        .platform = "Platform",
        .process_label = "ProcessLabel",
        .resolver_configuration_path = "ResolvConfPath",
        .restart_count = "RestartCount",
        .size_read_write = "SizeRw",
        .size_root_filesystem = "SizeRootFs",
        .state = "State",
        .storage = "Storage",
    };
};

pub const ContainerMemoryStats = struct {
    commit_bytes: ?u64 = null,
    commit_peak_bytes: ?u64 = null,
    failcnt: ?u64 = null,
    limit: ?u64 = null,
    private_working_set: ?u64 = null,
    statistics: ?[]const EntryType(?u64) = null,
    usage: ?u64 = null,
    usage_max: ?u64 = null,

    pub const json = .{
        .commit_bytes = "commitbytes",
        .commit_peak_bytes = "commitpeakbytes",
        .failcnt = "failcnt",
        .limit = "limit",
        .private_working_set = "privateworkingset",
        .statistics = "stats",
        .usage = "usage",
        .usage_max = "max_usage",
    };
};

pub const ContainerNetworkStats = struct {
    endpoint_id: ?[]const u8 = null,
    instance_id: ?[]const u8 = null,
    rx_bytes: ?u64 = null,
    rx_dropped: ?u64 = null,
    rx_errors: ?u64 = null,
    rx_packets: ?u64 = null,
    tx_bytes: ?u64 = null,
    tx_dropped: ?u64 = null,
    tx_errors: ?u64 = null,
    tx_packets: ?u64 = null,

    pub const json = .{
        .endpoint_id = "endpoint_id",
        .instance_id = "instance_id",
        .rx_bytes = "rx_bytes",
        .rx_dropped = "rx_dropped",
        .rx_errors = "rx_errors",
        .rx_packets = "rx_packets",
        .tx_bytes = "tx_bytes",
        .tx_dropped = "tx_dropped",
        .tx_errors = "tx_errors",
        .tx_packets = "tx_packets",
    };
};

pub const ContainerPIDsStats = struct {
    current: ?u64 = null,
    limit: ?u64 = null,

    pub const json = .{ .current = "current", .limit = "limit" };
};

pub const ContainerPruneResponse = struct {
    containers_deleted: ?[]const []const u8 = null,
    space_reclaimed: ?i64 = null,

    pub const json = .{
        .containers_deleted = "ContainersDeleted",
        .space_reclaimed = "SpaceReclaimed",
    };
};

pub const ContainerState = struct {
    dead: ?bool = null,
    error_message: ?[]const u8 = null,
    exit_code: ?i64 = null,
    finished_at: ?[]const u8 = null,
    health: ?Health = null,
    oom_killed: ?bool = null,
    paused: ?bool = null,
    pid: ?i64 = null,
    restarting: ?bool = null,
    running: ?bool = null,
    started_at: ?[]const u8 = null,
    status: ?ContainerStateStatus = null,

    pub const json = .{
        .dead = "Dead",
        .error_message = "Error",
        .exit_code = "ExitCode",
        .finished_at = "FinishedAt",
        .health = "Health",
        .oom_killed = "OOMKilled",
        .paused = "Paused",
        .pid = "Pid",
        .restarting = "Restarting",
        .running = "Running",
        .started_at = "StartedAt",
        .status = "Status",
    };
};

pub const ContainerStateStatus = enum {
    created,
    dead,
    exited,
    paused,
    removing,
    restarting,
    running,
    unrecognized,

    pub const json = .{
        .created = "created",
        .dead = "dead",
        .exited = "exited",
        .paused = "paused",
        .removing = "removing",
        .restarting = "restarting",
        .running = "running",
    };
};

pub const ContainerStatsResponse = struct {
    block_io_statistics: ?ContainerBlkioStats = null,
    cpu_statistics: ?ContainerCPUStats = null,
    cpu_statistics_previous: ?ContainerCPUStats = null,
    id: ?[]const u8 = null,
    memory_statistics: ?ContainerMemoryStats = null,
    name: ?[]const u8 = null,
    networks: ?Raw = null,
    os_type: ?[]const u8 = null,
    pids_statistics: ?ContainerPIDsStats = null,
    preread: ?[]const u8 = null,
    process_count: ?u32 = null,
    read: ?[]const u8 = null,
    storage_statistics: ?ContainerStorageStats = null,

    pub const json = .{
        .block_io_statistics = "blkio_stats",
        .cpu_statistics = "cpu_stats",
        .cpu_statistics_previous = "precpu_stats",
        .id = "id",
        .memory_statistics = "memory_stats",
        .name = "name",
        .networks = "networks",
        .os_type = "os_type",
        .pids_statistics = "pids_stats",
        .preread = "preread",
        .process_count = "num_procs",
        .read = "read",
        .storage_statistics = "storage_stats",
    };
};

pub const ContainerStatus = struct {
    container_id: ?[]const u8 = null,
    exit_code: ?i64 = null,
    pid: ?i64 = null,

    pub const json = .{ .container_id = "ContainerID", .exit_code = "ExitCode", .pid = "PID" };
};

pub const ContainerStorageStats = struct {
    read_count_normalized: ?u64 = null,
    read_size_bytes: ?u64 = null,
    write_count_normalized: ?u64 = null,
    write_size_bytes: ?u64 = null,

    pub const json = .{
        .read_count_normalized = "read_count_normalized",
        .read_size_bytes = "read_size_bytes",
        .write_count_normalized = "write_count_normalized",
        .write_size_bytes = "write_size_bytes",
    };
};

pub const ContainerSummary = struct {
    command: ?[]const u8 = null,
    created: ?i64 = null,
    health: ?ContainerSummaryHealth = null,
    host_config: ?ContainerSummaryHostConfig = null,
    id: ?[]const u8 = null,
    image: ?[]const u8 = null,
    image_id: ?[]const u8 = null,
    image_manifest_descriptor: ?OCIDescriptor = null,
    labels: ?[]const EntryType([]const u8) = null,
    mounts: ?[]const MountPoint = null,
    names: ?[]const []const u8 = null,
    network_settings: ?ContainerSummaryNetworkSettings = null,
    ports: ?[]const PortSummary = null,
    size_read_write: ?i64 = null,
    size_root_filesystem: ?i64 = null,
    state: ?ContainerSummaryState = null,
    status: ?[]const u8 = null,

    pub const json = .{
        .command = "Command",
        .created = "Created",
        .health = "Health",
        .host_config = "HostConfig",
        .id = "Id",
        .image = "Image",
        .image_id = "ImageID",
        .image_manifest_descriptor = "ImageManifestDescriptor",
        .labels = "Labels",
        .mounts = "Mounts",
        .names = "Names",
        .network_settings = "NetworkSettings",
        .ports = "Ports",
        .size_read_write = "SizeRw",
        .size_root_filesystem = "SizeRootFs",
        .state = "State",
        .status = "Status",
    };
};

pub const ContainerSummaryHealth = struct {
    failing_streak: ?i64 = null,
    status: ?ContainerSummaryHealthStatus = null,

    pub const json = .{ .failing_streak = "FailingStreak", .status = "Status" };
};

pub const ContainerSummaryHealthStatus = enum {
    healthy,
    none,
    starting,
    unhealthy,
    unrecognized,

    pub const json = .{
        .healthy = "healthy",
        .none = "none",
        .starting = "starting",
        .unhealthy = "unhealthy",
    };
};

pub const ContainerSummaryHostConfig = struct {
    annotations: ?[]const EntryType([]const u8) = null,
    network_mode: ?[]const u8 = null,

    pub const json = .{ .annotations = "Annotations", .network_mode = "NetworkMode" };
};

pub const ContainerSummaryNetworkSettings = struct {
    networks: ?[]const EntryType(EndpointSettings) = null,

    pub const json = .{ .networks = "Networks" };
};

pub const ContainerSummaryState = enum {
    created,
    dead,
    exited,
    paused,
    removing,
    restarting,
    running,
    unrecognized,

    pub const json = .{
        .created = "created",
        .dead = "dead",
        .exited = "exited",
        .paused = "paused",
        .removing = "removing",
        .restarting = "restarting",
        .running = "running",
    };
};

pub const ContainerThrottlingData = struct {
    periods: ?u64 = null,
    throttled_periods: ?u64 = null,
    throttled_time: ?u64 = null,

    pub const json = .{
        .periods = "periods",
        .throttled_periods = "throttled_periods",
        .throttled_time = "throttled_time",
    };
};

pub const ContainerTopResponse = struct {
    processes: ?[]const []const []const u8 = null,
    titles: ?[]const []const u8 = null,

    pub const json = .{ .processes = "Processes", .titles = "Titles" };
};

pub const ContainerUpdateBody = struct {
    block_io_device_read_bps: ?[]const ThrottleDevice = null,
    block_io_device_read_iops: ?[]const ThrottleDevice = null,
    block_io_device_write_bps: ?[]const ThrottleDevice = null,
    block_io_device_write_iops: ?[]const ThrottleDevice = null,
    block_io_weight: ?i64 = null,
    block_io_weight_device: ?[]const ContainerUpdateBodyBlkioWeightDeviceItem = null,
    cgroup_parent: ?[]const u8 = null,
    cpu_count: ?i64 = null,
    cpu_percent: ?i64 = null,
    cpu_period: ?i64 = null,
    cpu_quota: ?i64 = null,
    cpu_realtime_period: ?i64 = null,
    cpu_realtime_runtime: ?i64 = null,
    cpu_shares: ?i64 = null,
    cpuset_cpus: ?[]const u8 = null,
    cpuset_mems: ?[]const u8 = null,
    device_cgroup_rules: ?[]const []const u8 = null,
    device_requests: ?[]const DeviceRequest = null,
    devices: ?[]const DeviceMapping = null,
    initializer: ?bool = null,
    io_bandwidth_maximum: ?i64 = null,
    io_operations_maximum: ?i64 = null,
    memory: ?i64 = null,
    memory_reservation: ?i64 = null,
    memory_swap: ?i64 = null,
    memory_swappiness: ?i64 = null,
    nano_cpus: ?i64 = null,
    oom_kill_disable: ?bool = null,
    pids_limit: ?i64 = null,
    restart_policy: ?RestartPolicy = null,
    ulimits: ?[]const ContainerUpdateBodyUlimitsItem = null,

    pub const json = .{
        .block_io_device_read_bps = "BlkioDeviceReadBps",
        .block_io_device_read_iops = "BlkioDeviceReadIOps",
        .block_io_device_write_bps = "BlkioDeviceWriteBps",
        .block_io_device_write_iops = "BlkioDeviceWriteIOps",
        .block_io_weight = "BlkioWeight",
        .block_io_weight_device = "BlkioWeightDevice",
        .cgroup_parent = "CgroupParent",
        .cpu_count = "CpuCount",
        .cpu_percent = "CpuPercent",
        .cpu_period = "CpuPeriod",
        .cpu_quota = "CpuQuota",
        .cpu_realtime_period = "CpuRealtimePeriod",
        .cpu_realtime_runtime = "CpuRealtimeRuntime",
        .cpu_shares = "CpuShares",
        .cpuset_cpus = "CpusetCpus",
        .cpuset_mems = "CpusetMems",
        .device_cgroup_rules = "DeviceCgroupRules",
        .device_requests = "DeviceRequests",
        .devices = "Devices",
        .initializer = "Init",
        .io_bandwidth_maximum = "IOMaximumBandwidth",
        .io_operations_maximum = "IOMaximumIOps",
        .memory = "Memory",
        .memory_reservation = "MemoryReservation",
        .memory_swap = "MemorySwap",
        .memory_swappiness = "MemorySwappiness",
        .nano_cpus = "NanoCpus",
        .oom_kill_disable = "OomKillDisable",
        .pids_limit = "PidsLimit",
        .restart_policy = "RestartPolicy",
        .ulimits = "Ulimits",
    };
};

pub const ContainerUpdateBodyBlkioWeightDeviceItem = struct {
    path: ?[]const u8 = null,
    weight: ?i64 = null,

    pub const json = .{ .path = "Path", .weight = "Weight" };
};

pub const ContainerUpdateBodyUlimitsItem = struct {
    hard: ?i64 = null,
    name: ?[]const u8 = null,
    soft: ?i64 = null,

    pub const json = .{ .hard = "Hard", .name = "Name", .soft = "Soft" };
};

pub const ContainerUpdateResponse = struct {
    warnings: ?[]const []const u8 = null,

    pub const json = .{ .warnings = "Warnings" };
};

pub const ContainerWaitExitError = struct {
    message: ?[]const u8 = null,

    pub const json = .{ .message = "Message" };
};

pub const ContainerWaitResponse = struct {
    error_detail: ?ContainerWaitExitError = null,
    status_code: ?i64 = null,

    pub const json = .{ .error_detail = "Error", .status_code = "StatusCode" };
};

pub const ContainerdInfo = struct {
    address: ?[]const u8 = null,
    namespaces: ?ContainerdInfoNamespaces = null,

    pub const json = .{ .address = "Address", .namespaces = "Namespaces" };
};

pub const ContainerdInfoNamespaces = struct {
    containers: ?[]const u8 = null,
    plugins: ?[]const u8 = null,

    pub const json = .{ .containers = "Containers", .plugins = "Plugins" };
};

pub const ContainersDiskUsage = struct {
    active_count: ?i64 = null,
    count_total: ?i64 = null,
    items: ?[]const ContainerSummary = null,
    reclaimable: ?i64 = null,
    size_total: ?i64 = null,

    pub const json = .{
        .active_count = "ActiveCount",
        .count_total = "TotalCount",
        .items = "Items",
        .reclaimable = "Reclaimable",
        .size_total = "TotalSize",
    };
};

pub const CreateImageInfo = struct {
    error_detail: ?ErrorDetail = null,
    id: ?[]const u8 = null,
    progress_detail: ?ProgressDetail = null,
    status: ?[]const u8 = null,

    pub const json = .{
        .error_detail = "errorDetail",
        .id = "id",
        .progress_detail = "progressDetail",
        .status = "status",
    };
};

pub const DeviceInfo = struct {
    id: ?[]const u8 = null,
    source: ?[]const u8 = null,

    pub const json = .{ .id = "ID", .source = "Source" };
};

pub const DeviceMapping = struct {
    cgroup_permissions: ?[]const u8 = null,
    path_in_container: ?[]const u8 = null,
    path_on_host: ?[]const u8 = null,

    pub const json = .{
        .cgroup_permissions = "CgroupPermissions",
        .path_in_container = "PathInContainer",
        .path_on_host = "PathOnHost",
    };
};

pub const DeviceRequest = struct {
    capabilities: ?[]const []const []const u8 = null,
    count: ?i64 = null,
    device_ids: ?[]const []const u8 = null,
    driver: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,

    pub const json = .{
        .capabilities = "Capabilities",
        .count = "Count",
        .device_ids = "DeviceIDs",
        .driver = "Driver",
        .options = "Options",
    };
};

pub const DistributionInspect = struct {
    descriptor: ?OCIDescriptor = null,
    platforms: ?[]const OCIPlatform = null,

    pub const json = .{ .descriptor = "Descriptor", .platforms = "Platforms" };
};

pub const Driver = struct {
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .name = "Name", .options = "Options" };
};

pub const DriverData = struct {
    data: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,

    pub const json = .{ .data = "Data", .name = "Name" };
};

pub const EndpointIPAMConfig = struct {
    ipv4_address: ?[]const u8 = null,
    ipv6_address: ?[]const u8 = null,
    link_local_ips: ?[]const []const u8 = null,

    pub const json = .{
        .ipv4_address = "IPv4Address",
        .ipv6_address = "IPv6Address",
        .link_local_ips = "LinkLocalIPs",
    };
};

pub const EndpointPortConfig = struct {
    name: ?[]const u8 = null,
    protocol: ?EndpointPortConfigProtocol = null,
    publish_mode: ?EndpointPortConfigPublishMode = null,
    published_port: ?i64 = null,
    target_port: ?i64 = null,

    pub const json = .{
        .name = "Name",
        .protocol = "Protocol",
        .publish_mode = "PublishMode",
        .published_port = "PublishedPort",
        .target_port = "TargetPort",
    };
};

pub const EndpointPortConfigProtocol = enum {
    sctp,
    tcp,
    udp,
    unrecognized,

    pub const json = .{ .sctp = "sctp", .tcp = "tcp", .udp = "udp" };
};

pub const EndpointPortConfigPublishMode = enum {
    host,
    ingress,
    unrecognized,

    pub const json = .{ .host = "host", .ingress = "ingress" };
};

pub const EndpointResource = struct {
    endpoint_id: ?[]const u8 = null,
    ipv4_address: ?[]const u8 = null,
    ipv6_address: ?[]const u8 = null,
    mac_address: ?[]const u8 = null,
    name: ?[]const u8 = null,

    pub const json = .{
        .endpoint_id = "EndpointID",
        .ipv4_address = "IPv4Address",
        .ipv6_address = "IPv6Address",
        .mac_address = "MacAddress",
        .name = "Name",
    };
};

pub const EndpointSettings = struct {
    aliases: ?[]const []const u8 = null,
    dns_names: ?[]const []const u8 = null,
    driver_options: ?[]const EntryType([]const u8) = null,
    endpoint_id: ?[]const u8 = null,
    gateway: ?[]const u8 = null,
    global_ipv6_address: ?[]const u8 = null,
    global_ipv6_prefix_length: ?i64 = null,
    gw_priority: ?i64 = null,
    ip_address: ?[]const u8 = null,
    ip_prefix_length: ?i64 = null,
    ipam_config: ?EndpointIPAMConfig = null,
    ipv6_gateway: ?[]const u8 = null,
    links: ?[]const []const u8 = null,
    mac_address: ?[]const u8 = null,
    network_id: ?[]const u8 = null,

    pub const json = .{
        .aliases = "Aliases",
        .dns_names = "DNSNames",
        .driver_options = "DriverOpts",
        .endpoint_id = "EndpointID",
        .gateway = "Gateway",
        .global_ipv6_address = "GlobalIPv6Address",
        .global_ipv6_prefix_length = "GlobalIPv6PrefixLen",
        .gw_priority = "GwPriority",
        .ip_address = "IPAddress",
        .ip_prefix_length = "IPPrefixLen",
        .ipam_config = "IPAMConfig",
        .ipv6_gateway = "IPv6Gateway",
        .links = "Links",
        .mac_address = "MacAddress",
        .network_id = "NetworkID",
    };
};

pub const EndpointSpec = struct {
    mode: ?EndpointSpecMode = null,
    ports: ?[]const EndpointPortConfig = null,

    pub const json = .{ .mode = "Mode", .ports = "Ports" };
};

pub const EndpointSpecMode = enum {
    dnsrr,
    unrecognized,
    vip,

    pub const json = .{ .dnsrr = "dnsrr", .vip = "vip" };
};

pub const EngineDescription = struct {
    engine_version: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    plugins: ?[]const EngineDescriptionPluginsItem = null,

    pub const json = .{
        .engine_version = "EngineVersion",
        .labels = "Labels",
        .plugins = "Plugins",
    };
};

pub const EngineDescriptionPluginsItem = struct {
    kind: ?[]const u8 = null,
    name: ?[]const u8 = null,

    pub const json = .{ .kind = "Type", .name = "Name" };
};

pub const ErrorDetail = struct {
    code: ?i64 = null,
    message: ?[]const u8 = null,

    pub const json = .{ .code = "code", .message = "message" };
};

pub const ErrorResponse = struct {
    message: ?[]const u8 = null,

    pub const json = .{ .message = "message" };
};

pub const EventActor = struct {
    attributes: ?[]const EntryType([]const u8) = null,
    id: ?[]const u8 = null,

    pub const json = .{ .attributes = "Attributes", .id = "ID" };
};

pub const EventMessage = struct {
    action: ?[]const u8 = null,
    actor: ?EventActor = null,
    kind: ?EventMessageType = null,
    scope: ?EventMessageScope = null,
    time: ?i64 = null,
    time_nano: ?i64 = null,

    pub const json = .{
        .action = "Action",
        .actor = "Actor",
        .kind = "Type",
        .scope = "scope",
        .time = "time",
        .time_nano = "timeNano",
    };
};

pub const EventMessageScope = enum {
    local,
    swarm,
    unrecognized,

    pub const json = .{ .local = "local", .swarm = "swarm" };
};

pub const EventMessageType = enum {
    builder,
    config,
    container,
    daemon,
    image,
    network,
    node,
    plugin,
    secret,
    service,
    unrecognized,
    volume,

    pub const json = .{
        .builder = "builder",
        .config = "config",
        .container = "container",
        .daemon = "daemon",
        .image = "image",
        .network = "network",
        .node = "node",
        .plugin = "plugin",
        .secret = "secret",
        .service = "service",
        .volume = "volume",
    };
};

pub const ExecConfig = struct {
    attach_stderr: ?bool = null,
    attach_stdin: ?bool = null,
    attach_stdout: ?bool = null,
    command: ?[]const []const u8 = null,
    console_size: ?[]const i64 = null,
    detach_keys: ?[]const u8 = null,
    environment: ?[]const []const u8 = null,
    privileged: ?bool = null,
    tty: ?bool = null,
    user: ?[]const u8 = null,
    working_directory: ?[]const u8 = null,

    pub const json = .{
        .attach_stderr = "AttachStderr",
        .attach_stdin = "AttachStdin",
        .attach_stdout = "AttachStdout",
        .command = "Cmd",
        .console_size = "ConsoleSize",
        .detach_keys = "DetachKeys",
        .environment = "Env",
        .privileged = "Privileged",
        .tty = "Tty",
        .user = "User",
        .working_directory = "WorkingDir",
    };
};

pub const ExecInspectResponse = struct {
    can_remove: ?bool = null,
    container_id: ?[]const u8 = null,
    detach_keys: ?[]const u8 = null,
    exit_code: ?i64 = null,
    id: ?[]const u8 = null,
    open_stderr: ?bool = null,
    open_stdin: ?bool = null,
    open_stdout: ?bool = null,
    pid: ?i64 = null,
    process_config: ?ProcessConfig = null,
    running: ?bool = null,

    pub const json = .{
        .can_remove = "CanRemove",
        .container_id = "ContainerID",
        .detach_keys = "DetachKeys",
        .exit_code = "ExitCode",
        .id = "ID",
        .open_stderr = "OpenStderr",
        .open_stdin = "OpenStdin",
        .open_stdout = "OpenStdout",
        .pid = "Pid",
        .process_config = "ProcessConfig",
        .running = "Running",
    };
};

pub const ExecStartConfig = struct {
    console_size: ?[]const i64 = null,
    detach: ?bool = null,
    tty: ?bool = null,

    pub const json = .{ .console_size = "ConsoleSize", .detach = "Detach", .tty = "Tty" };
};

pub const FilesystemChange = struct {
    kind: ?u8 = null,
    path: ?[]const u8 = null,

    pub const json = .{ .kind = "Kind", .path = "Path" };
};

pub const FirewallInfo = struct {
    driver: ?[]const u8 = null,
    information: ?[]const []const []const u8 = null,

    pub const json = .{ .driver = "Driver", .information = "Info" };
};

pub const Health = struct {
    failing_streak: ?i64 = null,
    log: ?[]const HealthcheckResult = null,
    status: ?HealthStatus = null,

    pub const json = .{ .failing_streak = "FailingStreak", .log = "Log", .status = "Status" };
};

pub const HealthConfig = struct {
    interval: ?i64 = null,
    retries: ?i64 = null,
    start_interval: ?i64 = null,
    start_period: ?i64 = null,
    test_command: ?[]const []const u8 = null,
    timeout: ?i64 = null,

    pub const json = .{
        .interval = "Interval",
        .retries = "Retries",
        .start_interval = "StartInterval",
        .start_period = "StartPeriod",
        .test_command = "Test",
        .timeout = "Timeout",
    };
};

pub const HealthStatus = enum {
    healthy,
    none,
    starting,
    unhealthy,
    unrecognized,

    pub const json = .{
        .healthy = "healthy",
        .none = "none",
        .starting = "starting",
        .unhealthy = "unhealthy",
    };
};

pub const HealthcheckResult = struct {
    end: ?[]const u8 = null,
    exit_code: ?i64 = null,
    output: ?[]const u8 = null,
    start: ?[]const u8 = null,

    pub const json = .{
        .end = "End",
        .exit_code = "ExitCode",
        .output = "Output",
        .start = "Start",
    };
};

pub const HostConfig = struct {
    annotations: ?[]const EntryType([]const u8) = null,
    auto_remove: ?bool = null,
    binds: ?[]const []const u8 = null,
    block_io_device_read_bps: ?[]const ThrottleDevice = null,
    block_io_device_read_iops: ?[]const ThrottleDevice = null,
    block_io_device_write_bps: ?[]const ThrottleDevice = null,
    block_io_device_write_iops: ?[]const ThrottleDevice = null,
    block_io_weight: ?i64 = null,
    block_io_weight_device: ?[]const HostConfigBlkioWeightDeviceItem = null,
    capability_add: ?[]const []const u8 = null,
    capability_drop: ?[]const []const u8 = null,
    cgroup: ?[]const u8 = null,
    cgroup_parent: ?[]const u8 = null,
    cgroupns_mode: ?HostConfigCgroupnsMode = null,
    console_size: ?[]const i64 = null,
    container_id_file: ?[]const u8 = null,
    cpu_count: ?i64 = null,
    cpu_percent: ?i64 = null,
    cpu_period: ?i64 = null,
    cpu_quota: ?i64 = null,
    cpu_realtime_period: ?i64 = null,
    cpu_realtime_runtime: ?i64 = null,
    cpu_shares: ?i64 = null,
    cpuset_cpus: ?[]const u8 = null,
    cpuset_mems: ?[]const u8 = null,
    device_cgroup_rules: ?[]const []const u8 = null,
    device_requests: ?[]const DeviceRequest = null,
    devices: ?[]const DeviceMapping = null,
    dns: ?[]const []const u8 = null,
    dns_options: ?[]const []const u8 = null,
    dns_search: ?[]const []const u8 = null,
    extra_hosts: ?[]const []const u8 = null,
    group_add: ?[]const []const u8 = null,
    initializer: ?bool = null,
    io_bandwidth_maximum: ?i64 = null,
    io_operations_maximum: ?i64 = null,
    ipc_mode: ?[]const u8 = null,
    isolation: ?HostConfigIsolation = null,
    links: ?[]const []const u8 = null,
    log_config: ?HostConfigLogConfig = null,
    masked_paths: ?[]const []const u8 = null,
    memory: ?i64 = null,
    memory_reservation: ?i64 = null,
    memory_swap: ?i64 = null,
    memory_swappiness: ?i64 = null,
    mounts: ?[]const Mount = null,
    nano_cpus: ?i64 = null,
    network_mode: ?[]const u8 = null,
    oom_kill_disable: ?bool = null,
    oom_score_adjustment: ?i64 = null,
    pid_mode: ?[]const u8 = null,
    pids_limit: ?i64 = null,
    port_bindings: ?[]const EntryType(?[]const PortBinding) = null,
    privileged: ?bool = null,
    publish_all_ports: ?bool = null,
    readonly_paths: ?[]const []const u8 = null,
    readonly_rootfs: ?bool = null,
    restart_policy: ?RestartPolicy = null,
    runtime: ?[]const u8 = null,
    security_options: ?[]const []const u8 = null,
    shared_memory_size: ?i64 = null,
    storage_options: ?[]const EntryType([]const u8) = null,
    sysctls: ?[]const EntryType([]const u8) = null,
    tmpfs: ?[]const EntryType([]const u8) = null,
    ulimits: ?[]const HostConfigUlimitsItem = null,
    userns_mode: ?[]const u8 = null,
    uts_mode: ?[]const u8 = null,
    volume_driver: ?[]const u8 = null,
    volumes_from: ?[]const []const u8 = null,

    pub const json = .{
        .annotations = "Annotations",
        .auto_remove = "AutoRemove",
        .binds = "Binds",
        .block_io_device_read_bps = "BlkioDeviceReadBps",
        .block_io_device_read_iops = "BlkioDeviceReadIOps",
        .block_io_device_write_bps = "BlkioDeviceWriteBps",
        .block_io_device_write_iops = "BlkioDeviceWriteIOps",
        .block_io_weight = "BlkioWeight",
        .block_io_weight_device = "BlkioWeightDevice",
        .capability_add = "CapAdd",
        .capability_drop = "CapDrop",
        .cgroup = "Cgroup",
        .cgroup_parent = "CgroupParent",
        .cgroupns_mode = "CgroupnsMode",
        .console_size = "ConsoleSize",
        .container_id_file = "ContainerIDFile",
        .cpu_count = "CpuCount",
        .cpu_percent = "CpuPercent",
        .cpu_period = "CpuPeriod",
        .cpu_quota = "CpuQuota",
        .cpu_realtime_period = "CpuRealtimePeriod",
        .cpu_realtime_runtime = "CpuRealtimeRuntime",
        .cpu_shares = "CpuShares",
        .cpuset_cpus = "CpusetCpus",
        .cpuset_mems = "CpusetMems",
        .device_cgroup_rules = "DeviceCgroupRules",
        .device_requests = "DeviceRequests",
        .devices = "Devices",
        .dns = "Dns",
        .dns_options = "DnsOptions",
        .dns_search = "DnsSearch",
        .extra_hosts = "ExtraHosts",
        .group_add = "GroupAdd",
        .initializer = "Init",
        .io_bandwidth_maximum = "IOMaximumBandwidth",
        .io_operations_maximum = "IOMaximumIOps",
        .ipc_mode = "IpcMode",
        .isolation = "Isolation",
        .links = "Links",
        .log_config = "LogConfig",
        .masked_paths = "MaskedPaths",
        .memory = "Memory",
        .memory_reservation = "MemoryReservation",
        .memory_swap = "MemorySwap",
        .memory_swappiness = "MemorySwappiness",
        .mounts = "Mounts",
        .nano_cpus = "NanoCpus",
        .network_mode = "NetworkMode",
        .oom_kill_disable = "OomKillDisable",
        .oom_score_adjustment = "OomScoreAdj",
        .pid_mode = "PidMode",
        .pids_limit = "PidsLimit",
        .port_bindings = "PortBindings",
        .privileged = "Privileged",
        .publish_all_ports = "PublishAllPorts",
        .readonly_paths = "ReadonlyPaths",
        .readonly_rootfs = "ReadonlyRootfs",
        .restart_policy = "RestartPolicy",
        .runtime = "Runtime",
        .security_options = "SecurityOpt",
        .shared_memory_size = "ShmSize",
        .storage_options = "StorageOpt",
        .sysctls = "Sysctls",
        .tmpfs = "Tmpfs",
        .ulimits = "Ulimits",
        .userns_mode = "UsernsMode",
        .uts_mode = "UTSMode",
        .volume_driver = "VolumeDriver",
        .volumes_from = "VolumesFrom",
    };
};

pub const HostConfigBlkioWeightDeviceItem = struct {
    path: ?[]const u8 = null,
    weight: ?i64 = null,

    pub const json = .{ .path = "Path", .weight = "Weight" };
};

pub const HostConfigCgroupnsMode = enum {
    host,
    private,
    unrecognized,

    pub const json = .{ .host = "host", .private = "private" };
};

pub const HostConfigIsolation = enum {
    default,
    empty,
    hyperv,
    process,
    unrecognized,

    pub const json = .{
        .default = "default",
        .empty = "",
        .hyperv = "hyperv",
        .process = "process",
    };
};

pub const HostConfigLogConfig = struct {
    config: ?[]const EntryType([]const u8) = null,
    kind: ?HostConfigLogConfigType = null,

    pub const json = .{ .config = "Config", .kind = "Type" };
};

pub const HostConfigLogConfigType = enum {
    awslogs,
    etwlogs,
    fluentd,
    gelf,
    journald,
    json_file,
    local,
    none,
    splunk,
    syslog,
    unrecognized,

    pub const json = .{
        .awslogs = "awslogs",
        .etwlogs = "etwlogs",
        .fluentd = "fluentd",
        .gelf = "gelf",
        .journald = "journald",
        .json_file = "json-file",
        .local = "local",
        .none = "none",
        .splunk = "splunk",
        .syslog = "syslog",
    };
};

pub const HostConfigUlimitsItem = struct {
    hard: ?i64 = null,
    name: ?[]const u8 = null,
    soft: ?i64 = null,

    pub const json = .{ .hard = "Hard", .name = "Name", .soft = "Soft" };
};

pub const IDResponse = struct {
    id: ?[]const u8 = null,

    pub const json = .{ .id = "Id" };
};

pub const IPAM = struct {
    config: ?[]const IPAMConfig = null,
    driver: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .config = "Config", .driver = "Driver", .options = "Options" };
};

pub const IPAMConfig = struct {
    auxiliary_addresses: ?[]const EntryType([]const u8) = null,
    gateway: ?[]const u8 = null,
    ip_range: ?[]const u8 = null,
    subnet: ?[]const u8 = null,

    pub const json = .{
        .auxiliary_addresses = "AuxiliaryAddresses",
        .gateway = "Gateway",
        .ip_range = "IPRange",
        .subnet = "Subnet",
    };
};

pub const IPAMStatus = struct {
    subnets: ?[]const EntryType(SubnetStatus) = null,

    pub const json = .{ .subnets = "Subnets" };
};

pub const Identity = struct {
    build: ?[]const BuildIdentity = null,
    pull: ?[]const PullIdentity = null,
    signature: ?[]const SignatureIdentity = null,

    pub const json = .{ .build = "Build", .pull = "Pull", .signature = "Signature" };
};

pub const ImageConfig = struct {
    arguments_escaped: ?bool = null,
    command: ?[]const []const u8 = null,
    entrypoint: ?[]const []const u8 = null,
    environment: ?[]const []const u8 = null,
    exposed_ports: ?[]const EntryType(Empty) = null,
    healthcheck: ?HealthConfig = null,
    labels: ?[]const EntryType([]const u8) = null,
    on_build: ?[]const []const u8 = null,
    shell: ?[]const []const u8 = null,
    stop_signal: ?[]const u8 = null,
    user: ?[]const u8 = null,
    volumes: ?[]const EntryType(Empty) = null,
    working_directory: ?[]const u8 = null,

    pub const json = .{
        .arguments_escaped = "ArgsEscaped",
        .command = "Cmd",
        .entrypoint = "Entrypoint",
        .environment = "Env",
        .exposed_ports = "ExposedPorts",
        .healthcheck = "Healthcheck",
        .labels = "Labels",
        .on_build = "OnBuild",
        .shell = "Shell",
        .stop_signal = "StopSignal",
        .user = "User",
        .volumes = "Volumes",
        .working_directory = "WorkingDir",
    };
};

pub const ImageDeleteResponseItem = struct {
    deleted: ?[]const u8 = null,
    untagged: ?[]const u8 = null,

    pub const json = .{ .deleted = "Deleted", .untagged = "Untagged" };
};

pub const ImageHistoryResponseItem = struct {
    comment: ?[]const u8 = null,
    created: ?i64 = null,
    created_by: ?[]const u8 = null,
    id: ?[]const u8 = null,
    size: ?i64 = null,
    tags: ?[]const []const u8 = null,

    pub const json = .{
        .comment = "Comment",
        .created = "Created",
        .created_by = "CreatedBy",
        .id = "Id",
        .size = "Size",
        .tags = "Tags",
    };
};

pub const ImageID = struct {
    id: ?[]const u8 = null,

    pub const json = .{ .id = "ID" };
};

pub const ImageInspect = struct {
    architecture: ?[]const u8 = null,
    author: ?[]const u8 = null,
    comment: ?[]const u8 = null,
    config: ?ImageConfig = null,
    created: ?[]const u8 = null,
    descriptor: ?OCIDescriptor = null,
    graph_driver: ?DriverData = null,
    id: ?[]const u8 = null,
    identity: ?Identity = null,
    manifests: ?[]const ImageManifestSummary = null,
    metadata: ?ImageInspectMetadata = null,
    os: ?[]const u8 = null,
    os_version: ?[]const u8 = null,
    repository_digests: ?[]const []const u8 = null,
    repository_tags: ?[]const []const u8 = null,
    root_filesystem: ?ImageInspectRootFS = null,
    size: ?i64 = null,
    variant: ?[]const u8 = null,

    pub const json = .{
        .architecture = "Architecture",
        .author = "Author",
        .comment = "Comment",
        .config = "Config",
        .created = "Created",
        .descriptor = "Descriptor",
        .graph_driver = "GraphDriver",
        .id = "Id",
        .identity = "Identity",
        .manifests = "Manifests",
        .metadata = "Metadata",
        .os = "Os",
        .os_version = "OsVersion",
        .repository_digests = "RepoDigests",
        .repository_tags = "RepoTags",
        .root_filesystem = "RootFS",
        .size = "Size",
        .variant = "Variant",
    };
};

pub const ImageInspectMetadata = struct {
    tag_time_last: ?[]const u8 = null,

    pub const json = .{ .tag_time_last = "LastTagTime" };
};

pub const ImageInspectRootFS = struct {
    kind: ?[]const u8 = null,
    layers: ?[]const []const u8 = null,

    pub const json = .{ .kind = "Type", .layers = "Layers" };
};

pub const ImageManifestSummary = struct {
    attestation_data: ?ImageManifestSummaryAttestationData = null,
    available: ?bool = null,
    descriptor: ?OCIDescriptor = null,
    id: ?[]const u8 = null,
    image_data: ?ImageManifestSummaryImageData = null,
    kind: ?ImageManifestSummaryKind = null,
    size: ?ImageManifestSummarySize = null,

    pub const json = .{
        .attestation_data = "AttestationData",
        .available = "Available",
        .descriptor = "Descriptor",
        .id = "ID",
        .image_data = "ImageData",
        .kind = "Kind",
        .size = "Size",
    };
};

pub const ImageManifestSummaryAttestationData = struct {
    manifest_digest: ?[]const u8 = null,

    pub const json = .{ .manifest_digest = "For" };
};

pub const ImageManifestSummaryImageData = struct {
    containers: ?[]const []const u8 = null,
    identity: ?Identity = null,
    platform: ?OCIPlatform = null,
    size: ?ImageManifestSummaryImageDataSize = null,

    pub const json = .{
        .containers = "Containers",
        .identity = "Identity",
        .platform = "Platform",
        .size = "Size",
    };
};

pub const ImageManifestSummaryImageDataSize = struct {
    unpacked: ?i64 = null,

    pub const json = .{ .unpacked = "Unpacked" };
};

pub const ImageManifestSummaryKind = enum {
    attestation,
    image,
    unknown,
    unrecognized,

    pub const json = .{ .attestation = "attestation", .image = "image", .unknown = "unknown" };
};

pub const ImageManifestSummarySize = struct {
    content: ?i64 = null,
    total: ?i64 = null,

    pub const json = .{ .content = "Content", .total = "Total" };
};

pub const ImagePruneResponse = struct {
    images_deleted: ?[]const ImageDeleteResponseItem = null,
    space_reclaimed: ?i64 = null,

    pub const json = .{ .images_deleted = "ImagesDeleted", .space_reclaimed = "SpaceReclaimed" };
};

pub const ImageSearchResponseItem = struct {
    description: ?[]const u8 = null,
    is_automated: ?bool = null,
    is_official: ?bool = null,
    name: ?[]const u8 = null,
    star_count: ?i64 = null,

    pub const json = .{
        .description = "description",
        .is_automated = "is_automated",
        .is_official = "is_official",
        .name = "name",
        .star_count = "star_count",
    };
};

pub const ImageSummary = struct {
    containers: ?i64 = null,
    created: ?i64 = null,
    descriptor: ?OCIDescriptor = null,
    id: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    manifests: ?[]const ImageManifestSummary = null,
    parent_id: ?[]const u8 = null,
    repository_digests: ?[]const []const u8 = null,
    repository_tags: ?[]const []const u8 = null,
    shared_size: ?i64 = null,
    size: ?i64 = null,

    pub const json = .{
        .containers = "Containers",
        .created = "Created",
        .descriptor = "Descriptor",
        .id = "Id",
        .labels = "Labels",
        .manifests = "Manifests",
        .parent_id = "ParentId",
        .repository_digests = "RepoDigests",
        .repository_tags = "RepoTags",
        .shared_size = "SharedSize",
        .size = "Size",
    };
};

pub const ImagesDiskUsage = struct {
    active_count: ?i64 = null,
    count_total: ?i64 = null,
    items: ?[]const ImageSummary = null,
    reclaimable: ?i64 = null,
    size_total: ?i64 = null,

    pub const json = .{
        .active_count = "ActiveCount",
        .count_total = "TotalCount",
        .items = "Items",
        .reclaimable = "Reclaimable",
        .size_total = "TotalSize",
    };
};

pub const IndexInfo = struct {
    mirrors: ?[]const []const u8 = null,
    name: ?[]const u8 = null,
    official: ?bool = null,
    secure: ?bool = null,

    pub const json = .{
        .mirrors = "Mirrors",
        .name = "Name",
        .official = "Official",
        .secure = "Secure",
    };
};

pub const JoinTokens = struct {
    manager: ?[]const u8 = null,
    worker: ?[]const u8 = null,

    pub const json = .{ .manager = "Manager", .worker = "Worker" };
};

pub const KnownSignerIdentity = enum {
    dhi,
    unrecognized,

    pub const json = .{ .dhi = "DHI" };
};

pub const Limit = struct {
    memory_bytes: ?i64 = null,
    nano_cp_us: ?i64 = null,
    pids: ?i64 = null,

    pub const json = .{ .memory_bytes = "MemoryBytes", .nano_cp_us = "NanoCPUs", .pids = "Pids" };
};

pub const LocalNodeState = enum {
    active,
    empty,
    error_value,
    inactive,
    locked,
    pending,
    unrecognized,

    pub const json = .{
        .active = "active",
        .empty = "",
        .error_value = "error",
        .inactive = "inactive",
        .locked = "locked",
        .pending = "pending",
    };
};

pub const ManagerStatus = struct {
    address: ?[]const u8 = null,
    leader: ?bool = null,
    reachability: ?Reachability = null,

    pub const json = .{ .address = "Addr", .leader = "Leader", .reachability = "Reachability" };
};

pub const Mount = struct {
    bind_options: ?MountBindOptions = null,
    consistency: ?[]const u8 = null,
    image_options: ?MountImageOptions = null,
    kind: ?MountType = null,
    read_only: ?bool = null,
    source: ?[]const u8 = null,
    target: ?[]const u8 = null,
    tmpfs_options: ?MountTmpfsOptions = null,
    volume_options: ?MountVolumeOptions = null,

    pub const json = .{
        .bind_options = "BindOptions",
        .consistency = "Consistency",
        .image_options = "ImageOptions",
        .kind = "Type",
        .read_only = "ReadOnly",
        .source = "Source",
        .target = "Target",
        .tmpfs_options = "TmpfsOptions",
        .volume_options = "VolumeOptions",
    };
};

pub const MountBindOptions = struct {
    create_mountpoint: ?bool = null,
    non_recursive: ?bool = null,
    propagation: ?MountBindOptionsPropagation = null,
    read_only_force_recursive: ?bool = null,
    read_only_non_recursive: ?bool = null,

    pub const json = .{
        .create_mountpoint = "CreateMountpoint",
        .non_recursive = "NonRecursive",
        .propagation = "Propagation",
        .read_only_force_recursive = "ReadOnlyForceRecursive",
        .read_only_non_recursive = "ReadOnlyNonRecursive",
    };
};

pub const MountBindOptionsPropagation = enum {
    private,
    rprivate,
    rshared,
    rslave,
    shared,
    slave,
    unrecognized,

    pub const json = .{
        .private = "private",
        .rprivate = "rprivate",
        .rshared = "rshared",
        .rslave = "rslave",
        .shared = "shared",
        .slave = "slave",
    };
};

pub const MountImageOptions = struct {
    subpath: ?[]const u8 = null,

    pub const json = .{ .subpath = "Subpath" };
};

pub const MountPoint = struct {
    destination: ?[]const u8 = null,
    driver: ?[]const u8 = null,
    kind: ?MountType = null,
    mode: ?[]const u8 = null,
    name: ?[]const u8 = null,
    propagation: ?[]const u8 = null,
    read_write: ?bool = null,
    source: ?[]const u8 = null,

    pub const json = .{
        .destination = "Destination",
        .driver = "Driver",
        .kind = "Type",
        .mode = "Mode",
        .name = "Name",
        .propagation = "Propagation",
        .read_write = "RW",
        .source = "Source",
    };
};

pub const MountTmpfsOptions = struct {
    mode: ?i64 = null,
    options: ?[]const []const []const u8 = null,
    size_bytes: ?i64 = null,

    pub const json = .{ .mode = "Mode", .options = "Options", .size_bytes = "SizeBytes" };
};

pub const MountType = enum {
    bind,
    cluster,
    image,
    npipe,
    tmpfs,
    unrecognized,
    volume,

    pub const json = .{
        .bind = "bind",
        .cluster = "cluster",
        .image = "image",
        .npipe = "npipe",
        .tmpfs = "tmpfs",
        .volume = "volume",
    };
};

pub const MountVolumeOptions = struct {
    driver_config: ?MountVolumeOptionsDriverConfig = null,
    labels: ?[]const EntryType([]const u8) = null,
    no_copy: ?bool = null,
    subpath: ?[]const u8 = null,

    pub const json = .{
        .driver_config = "DriverConfig",
        .labels = "Labels",
        .no_copy = "NoCopy",
        .subpath = "Subpath",
    };
};

pub const MountVolumeOptionsDriverConfig = struct {
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .name = "Name", .options = "Options" };
};

pub const NRIInfo = struct {
    information: ?[]const []const []const u8 = null,

    pub const json = .{ .information = "Info" };
};

pub const Network = struct {
    attachable: ?bool = null,
    config_from: ?ConfigReference = null,
    config_only: ?bool = null,
    created: ?[]const u8 = null,
    driver: ?[]const u8 = null,
    enable_ipv4: ?bool = null,
    enable_ipv6: ?bool = null,
    id: ?[]const u8 = null,
    ingress: ?bool = null,
    internal: ?bool = null,
    ipam: ?IPAM = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,
    peers: ?[]const PeerInfo = null,
    scope: ?[]const u8 = null,

    pub const json = .{
        .attachable = "Attachable",
        .config_from = "ConfigFrom",
        .config_only = "ConfigOnly",
        .created = "Created",
        .driver = "Driver",
        .enable_ipv4 = "EnableIPv4",
        .enable_ipv6 = "EnableIPv6",
        .id = "Id",
        .ingress = "Ingress",
        .internal = "Internal",
        .ipam = "IPAM",
        .labels = "Labels",
        .name = "Name",
        .options = "Options",
        .peers = "Peers",
        .scope = "Scope",
    };
};

pub const NetworkAttachment = struct {
    addresses: ?[]const []const u8 = null,
    network: ?Network = null,

    pub const json = .{ .addresses = "Addresses", .network = "Network" };
};

pub const NetworkAttachmentConfig = struct {
    aliases: ?[]const []const u8 = null,
    driver_options: ?[]const EntryType([]const u8) = null,
    target: ?[]const u8 = null,

    pub const json = .{ .aliases = "Aliases", .driver_options = "DriverOpts", .target = "Target" };
};

pub const NetworkConnectRequest = struct {
    container: ?[]const u8 = null,
    endpoint_config: ?EndpointSettings = null,

    pub const json = .{ .container = "Container", .endpoint_config = "EndpointConfig" };
};

pub const NetworkCreateRequest = struct {
    attachable: ?bool = null,
    config_from: ?ConfigReference = null,
    config_only: ?bool = null,
    driver: ?[]const u8 = null,
    enable_ipv4: ?bool = null,
    enable_ipv6: ?bool = null,
    ingress: ?bool = null,
    internal: ?bool = null,
    ipam: ?IPAM = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,
    scope: ?[]const u8 = null,

    pub const json = .{
        .attachable = "Attachable",
        .config_from = "ConfigFrom",
        .config_only = "ConfigOnly",
        .driver = "Driver",
        .enable_ipv4 = "EnableIPv4",
        .enable_ipv6 = "EnableIPv6",
        .ingress = "Ingress",
        .internal = "Internal",
        .ipam = "IPAM",
        .labels = "Labels",
        .name = "Name",
        .options = "Options",
        .scope = "Scope",
    };
};

pub const NetworkCreateResponse = struct {
    id: ?[]const u8 = null,
    warning: ?[]const u8 = null,

    pub const json = .{ .id = "Id", .warning = "Warning" };
};

pub const NetworkDisconnectRequest = struct {
    container: ?[]const u8 = null,
    force: ?bool = null,

    pub const json = .{ .container = "Container", .force = "Force" };
};

pub const NetworkInspect = struct {
    attachable: ?bool = null,
    config_from: ?ConfigReference = null,
    config_only: ?bool = null,
    containers: ?[]const EntryType(EndpointResource) = null,
    created: ?[]const u8 = null,
    driver: ?[]const u8 = null,
    enable_ipv4: ?bool = null,
    enable_ipv6: ?bool = null,
    id: ?[]const u8 = null,
    ingress: ?bool = null,
    internal: ?bool = null,
    ipam: ?IPAM = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,
    peers: ?[]const PeerInfo = null,
    scope: ?[]const u8 = null,
    services: ?[]const EntryType(ServiceInfo) = null,
    status: ?NetworkStatus = null,

    pub const json = .{
        .attachable = "Attachable",
        .config_from = "ConfigFrom",
        .config_only = "ConfigOnly",
        .containers = "Containers",
        .created = "Created",
        .driver = "Driver",
        .enable_ipv4 = "EnableIPv4",
        .enable_ipv6 = "EnableIPv6",
        .id = "Id",
        .ingress = "Ingress",
        .internal = "Internal",
        .ipam = "IPAM",
        .labels = "Labels",
        .name = "Name",
        .options = "Options",
        .peers = "Peers",
        .scope = "Scope",
        .services = "Services",
        .status = "Status",
    };
};

pub const NetworkPruneResponse = struct {
    networks_deleted: ?[]const []const u8 = null,

    pub const json = .{ .networks_deleted = "NetworksDeleted" };
};

pub const NetworkSettings = struct {
    networks: ?[]const EntryType(EndpointSettings) = null,
    ports: ?[]const EntryType(?[]const PortBinding) = null,
    sandbox_id: ?[]const u8 = null,
    sandbox_key: ?[]const u8 = null,

    pub const json = .{
        .networks = "Networks",
        .ports = "Ports",
        .sandbox_id = "SandboxID",
        .sandbox_key = "SandboxKey",
    };
};

pub const NetworkStatus = struct {
    ipam: ?IPAMStatus = null,

    pub const json = .{ .ipam = "IPAM" };
};

pub const NetworkTaskInfo = struct {
    endpoint_id: ?[]const u8 = null,
    endpoint_ip: ?[]const u8 = null,
    information: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,

    pub const json = .{
        .endpoint_id = "EndpointID",
        .endpoint_ip = "EndpointIP",
        .information = "Info",
        .name = "Name",
    };
};

pub const NetworkingConfig = struct {
    endpoints_config: ?[]const EntryType(EndpointSettings) = null,

    pub const json = .{ .endpoints_config = "EndpointsConfig" };
};

pub const Node = struct {
    created_at: ?[]const u8 = null,
    description: ?NodeDescription = null,
    id: ?[]const u8 = null,
    manager_status: ?ManagerStatus = null,
    specification: ?NodeSpec = null,
    status: ?NodeStatus = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .description = "Description",
        .id = "ID",
        .manager_status = "ManagerStatus",
        .specification = "Spec",
        .status = "Status",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const NodeDescription = struct {
    engine: ?EngineDescription = null,
    hostname: ?[]const u8 = null,
    platform: ?Platform = null,
    resources: ?ResourceObject = null,
    tls_information: ?TLSInfo = null,

    pub const json = .{
        .engine = "Engine",
        .hostname = "Hostname",
        .platform = "Platform",
        .resources = "Resources",
        .tls_information = "TLSInfo",
    };
};

pub const NodeSpec = struct {
    availability: ?NodeSpecAvailability = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    role: ?NodeSpecRole = null,

    pub const json = .{
        .availability = "Availability",
        .labels = "Labels",
        .name = "Name",
        .role = "Role",
    };
};

pub const NodeSpecAvailability = enum {
    active,
    drain,
    pause,
    unrecognized,

    pub const json = .{ .active = "active", .drain = "drain", .pause = "pause" };
};

pub const NodeSpecRole = enum {
    manager,
    unrecognized,
    worker,

    pub const json = .{ .manager = "manager", .worker = "worker" };
};

pub const NodeState = enum {
    disconnected,
    down,
    ready,
    unknown,
    unrecognized,

    pub const json = .{
        .disconnected = "disconnected",
        .down = "down",
        .ready = "ready",
        .unknown = "unknown",
    };
};

pub const NodeStatus = struct {
    address: ?[]const u8 = null,
    message: ?[]const u8 = null,
    state: ?NodeState = null,

    pub const json = .{ .address = "Addr", .message = "Message", .state = "State" };
};

pub const OCIDescriptor = struct {
    annotations: ?[]const EntryType([]const u8) = null,
    artifact_type: ?[]const u8 = null,
    data: ?[]const u8 = null,
    digest: ?[]const u8 = null,
    media_type: ?[]const u8 = null,
    platform: ?OCIPlatform = null,
    size: ?i64 = null,
    urls: ?[]const []const u8 = null,

    pub const json = .{
        .annotations = "annotations",
        .artifact_type = "artifactType",
        .data = "data",
        .digest = "digest",
        .media_type = "mediaType",
        .platform = "platform",
        .size = "size",
        .urls = "urls",
    };
};

pub const OCIPlatform = struct {
    architecture: ?[]const u8 = null,
    os: ?[]const u8 = null,
    os_features: ?[]const []const u8 = null,
    os_version: ?[]const u8 = null,
    variant: ?[]const u8 = null,

    pub const json = .{
        .architecture = "architecture",
        .os = "os",
        .os_features = "os.features",
        .os_version = "os.version",
        .variant = "variant",
    };
};

pub const ObjectVersion = struct {
    index: ?u64 = null,

    pub const json = .{ .index = "Index" };
};

pub const PeerInfo = struct {
    ip: ?[]const u8 = null,
    name: ?[]const u8 = null,

    pub const json = .{ .ip = "IP", .name = "Name" };
};

pub const PeerNode = struct {
    address: ?[]const u8 = null,
    node_id: ?[]const u8 = null,

    pub const json = .{ .address = "Addr", .node_id = "NodeID" };
};

pub const Platform = struct {
    architecture: ?[]const u8 = null,
    os: ?[]const u8 = null,

    pub const json = .{ .architecture = "Architecture", .os = "OS" };
};

pub const Plugin = struct {
    config: ?PluginConfig = null,
    enabled: ?bool = null,
    id: ?[]const u8 = null,
    name: ?[]const u8 = null,
    plugin_reference: ?[]const u8 = null,
    settings: ?PluginSettings = null,

    pub const json = .{
        .config = "Config",
        .enabled = "Enabled",
        .id = "Id",
        .name = "Name",
        .plugin_reference = "PluginReference",
        .settings = "Settings",
    };
};

pub const PluginConfig = struct {
    arguments: ?PluginConfigArgs = null,
    description: ?[]const u8 = null,
    documentation: ?[]const u8 = null,
    entrypoint: ?[]const []const u8 = null,
    environment: ?[]const PluginEnv = null,
    interface: ?PluginConfigInterface = null,
    ipc_host: ?bool = null,
    linux: ?PluginConfigLinux = null,
    mounts: ?[]const PluginMount = null,
    network: ?PluginConfigNetwork = null,
    pid_host: ?bool = null,
    propagated_mount: ?[]const u8 = null,
    rootfs: ?PluginConfigRootfs = null,
    user: ?PluginConfigUser = null,
    work_directory: ?[]const u8 = null,

    pub const json = .{
        .arguments = "Args",
        .description = "Description",
        .documentation = "Documentation",
        .entrypoint = "Entrypoint",
        .environment = "Env",
        .interface = "Interface",
        .ipc_host = "IpcHost",
        .linux = "Linux",
        .mounts = "Mounts",
        .network = "Network",
        .pid_host = "PidHost",
        .propagated_mount = "PropagatedMount",
        .rootfs = "rootfs",
        .user = "User",
        .work_directory = "WorkDir",
    };
};

pub const PluginConfigArgs = struct {
    description: ?[]const u8 = null,
    name: ?[]const u8 = null,
    settable: ?[]const []const u8 = null,
    value: ?[]const []const u8 = null,

    pub const json = .{
        .description = "Description",
        .name = "Name",
        .settable = "Settable",
        .value = "Value",
    };
};

pub const PluginConfigInterface = struct {
    protocol_scheme: ?PluginConfigInterfaceProtocolScheme = null,
    socket: ?[]const u8 = null,
    types: ?[]const []const u8 = null,

    pub const json = .{ .protocol_scheme = "ProtocolScheme", .socket = "Socket", .types = "Types" };
};

pub const PluginConfigInterfaceProtocolScheme = enum {
    empty,
    moby_plugins_http_v1,
    unrecognized,

    pub const json = .{ .empty = "", .moby_plugins_http_v1 = "moby.plugins.http/v1" };
};

pub const PluginConfigLinux = struct {
    allow_all_devices: ?bool = null,
    capabilities: ?[]const []const u8 = null,
    devices: ?[]const PluginDevice = null,

    pub const json = .{
        .allow_all_devices = "AllowAllDevices",
        .capabilities = "Capabilities",
        .devices = "Devices",
    };
};

pub const PluginConfigNetwork = struct {
    kind: ?[]const u8 = null,

    pub const json = .{ .kind = "Type" };
};

pub const PluginConfigRootfs = struct {
    diff_ids: ?[]const []const u8 = null,
    kind: ?[]const u8 = null,

    pub const json = .{ .diff_ids = "diff_ids", .kind = "type" };
};

pub const PluginConfigUser = struct {
    gid: ?u32 = null,
    uid: ?u32 = null,

    pub const json = .{ .gid = "GID", .uid = "UID" };
};

pub const PluginDevice = struct {
    description: ?[]const u8 = null,
    name: ?[]const u8 = null,
    path: ?[]const u8 = null,
    settable: ?[]const []const u8 = null,

    pub const json = .{
        .description = "Description",
        .name = "Name",
        .path = "Path",
        .settable = "Settable",
    };
};

pub const PluginEnv = struct {
    description: ?[]const u8 = null,
    name: ?[]const u8 = null,
    settable: ?[]const []const u8 = null,
    value: ?[]const u8 = null,

    pub const json = .{
        .description = "Description",
        .name = "Name",
        .settable = "Settable",
        .value = "Value",
    };
};

pub const PluginMount = struct {
    description: ?[]const u8 = null,
    destination: ?[]const u8 = null,
    kind: ?[]const u8 = null,
    name: ?[]const u8 = null,
    options: ?[]const []const u8 = null,
    settable: ?[]const []const u8 = null,
    source: ?[]const u8 = null,

    pub const json = .{
        .description = "Description",
        .destination = "Destination",
        .kind = "Type",
        .name = "Name",
        .options = "Options",
        .settable = "Settable",
        .source = "Source",
    };
};

pub const PluginPrivilege = struct {
    description: ?[]const u8 = null,
    name: ?[]const u8 = null,
    value: ?[]const []const u8 = null,

    pub const json = .{ .description = "Description", .name = "Name", .value = "Value" };
};

pub const PluginSettings = struct {
    arguments: ?[]const []const u8 = null,
    devices: ?[]const PluginDevice = null,
    environment: ?[]const []const u8 = null,
    mounts: ?[]const PluginMount = null,

    pub const json = .{
        .arguments = "Args",
        .devices = "Devices",
        .environment = "Env",
        .mounts = "Mounts",
    };
};

pub const PluginsInfo = struct {
    authorization: ?[]const []const u8 = null,
    log: ?[]const []const u8 = null,
    network: ?[]const []const u8 = null,
    volume: ?[]const []const u8 = null,

    pub const json = .{
        .authorization = "Authorization",
        .log = "Log",
        .network = "Network",
        .volume = "Volume",
    };
};

pub const PortBinding = struct {
    host_ip: ?[]const u8 = null,
    host_port: ?[]const u8 = null,

    pub const json = .{ .host_ip = "HostIp", .host_port = "HostPort" };
};

pub const PortStatus = struct {
    ports: ?[]const EndpointPortConfig = null,

    pub const json = .{ .ports = "Ports" };
};

pub const PortSummary = struct {
    ip: ?[]const u8 = null,
    kind: ?PortSummaryType = null,
    private_port: ?u16 = null,
    public_port: ?u16 = null,

    pub const json = .{
        .ip = "IP",
        .kind = "Type",
        .private_port = "PrivatePort",
        .public_port = "PublicPort",
    };
};

pub const PortSummaryType = enum {
    sctp,
    tcp,
    udp,
    unrecognized,

    pub const json = .{ .sctp = "sctp", .tcp = "tcp", .udp = "udp" };
};

pub const ProcessConfig = struct {
    arguments: ?[]const []const u8 = null,
    entrypoint: ?[]const u8 = null,
    privileged: ?bool = null,
    tty: ?bool = null,
    user: ?[]const u8 = null,

    pub const json = .{
        .arguments = "arguments",
        .entrypoint = "entrypoint",
        .privileged = "privileged",
        .tty = "tty",
        .user = "user",
    };
};

pub const ProgressDetail = struct {
    current: ?i64 = null,
    total: ?i64 = null,

    pub const json = .{ .current = "current", .total = "total" };
};

pub const PullIdentity = struct {
    repository: ?[]const u8 = null,

    pub const json = .{ .repository = "Repository" };
};

pub const PushImageInfo = struct {
    aux: ?Raw = null,
    error_detail: ?ErrorDetail = null,
    progress_detail: ?ProgressDetail = null,
    status: ?[]const u8 = null,

    pub const json = .{
        .aux = "aux",
        .error_detail = "errorDetail",
        .progress_detail = "progressDetail",
        .status = "status",
    };
};

pub const Reachability = enum {
    reachable,
    unknown,
    unreachable_value,
    unrecognized,

    pub const json = .{
        .reachable = "reachable",
        .unknown = "unknown",
        .unreachable_value = "unreachable",
    };
};

pub const RegistryServiceConfig = struct {
    index_configs: ?[]const EntryType(IndexInfo) = null,
    insecure_registry_cid_rs: ?[]const []const u8 = null,
    mirrors: ?[]const []const u8 = null,

    pub const json = .{
        .index_configs = "IndexConfigs",
        .insecure_registry_cid_rs = "InsecureRegistryCIDRs",
        .mirrors = "Mirrors",
    };
};

pub const ResourceObject = struct {
    generic_resources: ?[]const ResourceObjectGenericResourcesItem = null,
    memory_bytes: ?i64 = null,
    nano_cp_us: ?i64 = null,

    pub const json = .{
        .generic_resources = "GenericResources",
        .memory_bytes = "MemoryBytes",
        .nano_cp_us = "NanoCPUs",
    };
};

pub const ResourceObjectGenericResourcesItem = struct {
    discrete_resource_specification: ?ResourceObjectGenericResourcesItemDiscreteResourceSpec = null,
    named_resource_specification: ?ResourceObjectGenericResourcesItemNamedResourceSpec = null,

    pub const json = .{
        .discrete_resource_specification = "DiscreteResourceSpec",
        .named_resource_specification = "NamedResourceSpec",
    };
};

pub const ResourceObjectGenericResourcesItemDiscreteResourceSpec = struct {
    kind: ?[]const u8 = null,
    value: ?i64 = null,

    pub const json = .{ .kind = "Kind", .value = "Value" };
};

pub const ResourceObjectGenericResourcesItemNamedResourceSpec = struct {
    kind: ?[]const u8 = null,
    value: ?[]const u8 = null,

    pub const json = .{ .kind = "Kind", .value = "Value" };
};

pub const Resources = struct {
    block_io_device_read_bps: ?[]const ThrottleDevice = null,
    block_io_device_read_iops: ?[]const ThrottleDevice = null,
    block_io_device_write_bps: ?[]const ThrottleDevice = null,
    block_io_device_write_iops: ?[]const ThrottleDevice = null,
    block_io_weight: ?i64 = null,
    block_io_weight_device: ?[]const ResourcesBlkioWeightDeviceItem = null,
    cgroup_parent: ?[]const u8 = null,
    cpu_count: ?i64 = null,
    cpu_percent: ?i64 = null,
    cpu_period: ?i64 = null,
    cpu_quota: ?i64 = null,
    cpu_realtime_period: ?i64 = null,
    cpu_realtime_runtime: ?i64 = null,
    cpu_shares: ?i64 = null,
    cpuset_cpus: ?[]const u8 = null,
    cpuset_mems: ?[]const u8 = null,
    device_cgroup_rules: ?[]const []const u8 = null,
    device_requests: ?[]const DeviceRequest = null,
    devices: ?[]const DeviceMapping = null,
    initializer: ?bool = null,
    io_bandwidth_maximum: ?i64 = null,
    io_operations_maximum: ?i64 = null,
    memory: ?i64 = null,
    memory_reservation: ?i64 = null,
    memory_swap: ?i64 = null,
    memory_swappiness: ?i64 = null,
    nano_cpus: ?i64 = null,
    oom_kill_disable: ?bool = null,
    pids_limit: ?i64 = null,
    ulimits: ?[]const ResourcesUlimitsItem = null,

    pub const json = .{
        .block_io_device_read_bps = "BlkioDeviceReadBps",
        .block_io_device_read_iops = "BlkioDeviceReadIOps",
        .block_io_device_write_bps = "BlkioDeviceWriteBps",
        .block_io_device_write_iops = "BlkioDeviceWriteIOps",
        .block_io_weight = "BlkioWeight",
        .block_io_weight_device = "BlkioWeightDevice",
        .cgroup_parent = "CgroupParent",
        .cpu_count = "CpuCount",
        .cpu_percent = "CpuPercent",
        .cpu_period = "CpuPeriod",
        .cpu_quota = "CpuQuota",
        .cpu_realtime_period = "CpuRealtimePeriod",
        .cpu_realtime_runtime = "CpuRealtimeRuntime",
        .cpu_shares = "CpuShares",
        .cpuset_cpus = "CpusetCpus",
        .cpuset_mems = "CpusetMems",
        .device_cgroup_rules = "DeviceCgroupRules",
        .device_requests = "DeviceRequests",
        .devices = "Devices",
        .initializer = "Init",
        .io_bandwidth_maximum = "IOMaximumBandwidth",
        .io_operations_maximum = "IOMaximumIOps",
        .memory = "Memory",
        .memory_reservation = "MemoryReservation",
        .memory_swap = "MemorySwap",
        .memory_swappiness = "MemorySwappiness",
        .nano_cpus = "NanoCpus",
        .oom_kill_disable = "OomKillDisable",
        .pids_limit = "PidsLimit",
        .ulimits = "Ulimits",
    };
};

pub const ResourcesBlkioWeightDeviceItem = struct {
    path: ?[]const u8 = null,
    weight: ?i64 = null,

    pub const json = .{ .path = "Path", .weight = "Weight" };
};

pub const ResourcesUlimitsItem = struct {
    hard: ?i64 = null,
    name: ?[]const u8 = null,
    soft: ?i64 = null,

    pub const json = .{ .hard = "Hard", .name = "Name", .soft = "Soft" };
};

pub const RestartPolicy = struct {
    name: ?RestartPolicyName = null,
    retry_count_maximum: ?i64 = null,

    pub const json = .{ .name = "Name", .retry_count_maximum = "MaximumRetryCount" };
};

pub const RestartPolicyName = enum {
    always,
    empty,
    no,
    on_failure,
    unless_stopped,
    unrecognized,

    pub const json = .{
        .always = "always",
        .empty = "",
        .no = "no",
        .on_failure = "on-failure",
        .unless_stopped = "unless-stopped",
    };
};

pub const RootFSStorage = struct {
    snapshot: ?RootFSStorageSnapshot = null,

    pub const json = .{ .snapshot = "Snapshot" };
};

pub const RootFSStorageSnapshot = struct {
    name: ?[]const u8 = null,

    pub const json = .{ .name = "Name" };
};

pub const Runtime = struct {
    path: ?[]const u8 = null,
    runtime_arguments: ?[]const []const u8 = null,
    status: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .path = "path", .runtime_arguments = "runtimeArgs", .status = "status" };
};

pub const Secret = struct {
    created_at: ?[]const u8 = null,
    id: ?[]const u8 = null,
    specification: ?SecretSpec = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .id = "ID",
        .specification = "Spec",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const SecretCreateBody = struct {
    data: ?[]const u8 = null,
    driver: ?Driver = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    templating: ?Driver = null,

    pub const json = .{
        .data = "Data",
        .driver = "Driver",
        .labels = "Labels",
        .name = "Name",
        .templating = "Templating",
    };
};

pub const SecretSpec = struct {
    data: ?[]const u8 = null,
    driver: ?Driver = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    templating: ?Driver = null,

    pub const json = .{
        .data = "Data",
        .driver = "Driver",
        .labels = "Labels",
        .name = "Name",
        .templating = "Templating",
    };
};

pub const Service = struct {
    created_at: ?[]const u8 = null,
    endpoint: ?ServiceEndpoint = null,
    id: ?[]const u8 = null,
    job_status: ?ServiceJobStatus = null,
    service_status: ?ServiceServiceStatus = null,
    specification: ?ServiceSpec = null,
    update_status: ?ServiceUpdateStatus = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .endpoint = "Endpoint",
        .id = "ID",
        .job_status = "JobStatus",
        .service_status = "ServiceStatus",
        .specification = "Spec",
        .update_status = "UpdateStatus",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const ServiceCreateBody = struct {
    endpoint_specification: ?EndpointSpec = null,
    labels: ?[]const EntryType([]const u8) = null,
    mode: ?ServiceCreateBodyMode = null,
    name: ?[]const u8 = null,
    networks: ?[]const NetworkAttachmentConfig = null,
    rollback_config: ?ServiceCreateBodyRollbackConfig = null,
    task_template: ?TaskSpec = null,
    update_config: ?ServiceCreateBodyUpdateConfig = null,

    pub const json = .{
        .endpoint_specification = "EndpointSpec",
        .labels = "Labels",
        .mode = "Mode",
        .name = "Name",
        .networks = "Networks",
        .rollback_config = "RollbackConfig",
        .task_template = "TaskTemplate",
        .update_config = "UpdateConfig",
    };
};

pub const ServiceCreateBodyMode = struct {
    global: ?Raw = null,
    global_job: ?Raw = null,
    replicated: ?ServiceCreateBodyModeReplicated = null,
    replicated_job: ?ServiceCreateBodyModeReplicatedJob = null,

    pub const json = .{
        .global = "Global",
        .global_job = "GlobalJob",
        .replicated = "Replicated",
        .replicated_job = "ReplicatedJob",
    };
};

pub const ServiceCreateBodyModeReplicated = struct {
    replicas: ?i64 = null,

    pub const json = .{ .replicas = "Replicas" };
};

pub const ServiceCreateBodyModeReplicatedJob = struct {
    completions_total: ?i64 = null,
    concurrent_max: ?i64 = null,

    pub const json = .{
        .completions_total = "TotalCompletions",
        .concurrent_max = "MaxConcurrent",
    };
};

pub const ServiceCreateBodyRollbackConfig = struct {
    delay: ?i64 = null,
    failure_action: ?ServiceCreateBodyRollbackConfigFailureAction = null,
    failure_ratio_max: ?f64 = null,
    monitor: ?i64 = null,
    order: ?ServiceCreateBodyRollbackConfigOrder = null,
    parallelism: ?i64 = null,

    pub const json = .{
        .delay = "Delay",
        .failure_action = "FailureAction",
        .failure_ratio_max = "MaxFailureRatio",
        .monitor = "Monitor",
        .order = "Order",
        .parallelism = "Parallelism",
    };
};

pub const ServiceCreateBodyRollbackConfigFailureAction = enum {
    continue_value,
    pause,
    unrecognized,

    pub const json = .{ .continue_value = "continue", .pause = "pause" };
};

pub const ServiceCreateBodyRollbackConfigOrder = enum {
    start_first,
    stop_first,
    unrecognized,

    pub const json = .{ .start_first = "start-first", .stop_first = "stop-first" };
};

pub const ServiceCreateBodyUpdateConfig = struct {
    delay: ?i64 = null,
    failure_action: ?ServiceCreateBodyUpdateConfigFailureAction = null,
    failure_ratio_max: ?f64 = null,
    monitor: ?i64 = null,
    order: ?ServiceCreateBodyUpdateConfigOrder = null,
    parallelism: ?i64 = null,

    pub const json = .{
        .delay = "Delay",
        .failure_action = "FailureAction",
        .failure_ratio_max = "MaxFailureRatio",
        .monitor = "Monitor",
        .order = "Order",
        .parallelism = "Parallelism",
    };
};

pub const ServiceCreateBodyUpdateConfigFailureAction = enum {
    continue_value,
    pause,
    rollback,
    unrecognized,

    pub const json = .{ .continue_value = "continue", .pause = "pause", .rollback = "rollback" };
};

pub const ServiceCreateBodyUpdateConfigOrder = enum {
    start_first,
    stop_first,
    unrecognized,

    pub const json = .{ .start_first = "start-first", .stop_first = "stop-first" };
};

pub const ServiceCreateResponse = struct {
    id: ?[]const u8 = null,
    warnings: ?[]const []const u8 = null,

    pub const json = .{ .id = "ID", .warnings = "Warnings" };
};

pub const ServiceEndpoint = struct {
    ports: ?[]const EndpointPortConfig = null,
    specification: ?EndpointSpec = null,
    virtual_ips: ?[]const ServiceEndpointVirtualIPsItem = null,

    pub const json = .{ .ports = "Ports", .specification = "Spec", .virtual_ips = "VirtualIPs" };
};

pub const ServiceEndpointVirtualIPsItem = struct {
    address: ?[]const u8 = null,
    network_id: ?[]const u8 = null,

    pub const json = .{ .address = "Addr", .network_id = "NetworkID" };
};

pub const ServiceInfo = struct {
    local_load_balancer_index: ?i64 = null,
    ports: ?[]const []const u8 = null,
    tasks: ?[]const NetworkTaskInfo = null,
    vip: ?[]const u8 = null,

    pub const json = .{
        .local_load_balancer_index = "LocalLBIndex",
        .ports = "Ports",
        .tasks = "Tasks",
        .vip = "VIP",
    };
};

pub const ServiceJobStatus = struct {
    execution_last: ?[]const u8 = null,
    job_iteration: ?ObjectVersion = null,

    pub const json = .{ .execution_last = "LastExecution", .job_iteration = "JobIteration" };
};

pub const ServiceServiceStatus = struct {
    completed_tasks: ?u64 = null,
    desired_tasks: ?u64 = null,
    running_tasks: ?u64 = null,

    pub const json = .{
        .completed_tasks = "CompletedTasks",
        .desired_tasks = "DesiredTasks",
        .running_tasks = "RunningTasks",
    };
};

pub const ServiceSpec = struct {
    endpoint_specification: ?EndpointSpec = null,
    labels: ?[]const EntryType([]const u8) = null,
    mode: ?ServiceSpecMode = null,
    name: ?[]const u8 = null,
    networks: ?[]const NetworkAttachmentConfig = null,
    rollback_config: ?ServiceSpecRollbackConfig = null,
    task_template: ?TaskSpec = null,
    update_config: ?ServiceSpecUpdateConfig = null,

    pub const json = .{
        .endpoint_specification = "EndpointSpec",
        .labels = "Labels",
        .mode = "Mode",
        .name = "Name",
        .networks = "Networks",
        .rollback_config = "RollbackConfig",
        .task_template = "TaskTemplate",
        .update_config = "UpdateConfig",
    };
};

pub const ServiceSpecMode = struct {
    global: ?Raw = null,
    global_job: ?Raw = null,
    replicated: ?ServiceSpecModeReplicated = null,
    replicated_job: ?ServiceSpecModeReplicatedJob = null,

    pub const json = .{
        .global = "Global",
        .global_job = "GlobalJob",
        .replicated = "Replicated",
        .replicated_job = "ReplicatedJob",
    };
};

pub const ServiceSpecModeReplicated = struct {
    replicas: ?i64 = null,

    pub const json = .{ .replicas = "Replicas" };
};

pub const ServiceSpecModeReplicatedJob = struct {
    completions_total: ?i64 = null,
    concurrent_max: ?i64 = null,

    pub const json = .{
        .completions_total = "TotalCompletions",
        .concurrent_max = "MaxConcurrent",
    };
};

pub const ServiceSpecRollbackConfig = struct {
    delay: ?i64 = null,
    failure_action: ?ServiceSpecRollbackConfigFailureAction = null,
    failure_ratio_max: ?f64 = null,
    monitor: ?i64 = null,
    order: ?ServiceSpecRollbackConfigOrder = null,
    parallelism: ?i64 = null,

    pub const json = .{
        .delay = "Delay",
        .failure_action = "FailureAction",
        .failure_ratio_max = "MaxFailureRatio",
        .monitor = "Monitor",
        .order = "Order",
        .parallelism = "Parallelism",
    };
};

pub const ServiceSpecRollbackConfigFailureAction = enum {
    continue_value,
    pause,
    unrecognized,

    pub const json = .{ .continue_value = "continue", .pause = "pause" };
};

pub const ServiceSpecRollbackConfigOrder = enum {
    start_first,
    stop_first,
    unrecognized,

    pub const json = .{ .start_first = "start-first", .stop_first = "stop-first" };
};

pub const ServiceSpecUpdateConfig = struct {
    delay: ?i64 = null,
    failure_action: ?ServiceSpecUpdateConfigFailureAction = null,
    failure_ratio_max: ?f64 = null,
    monitor: ?i64 = null,
    order: ?ServiceSpecUpdateConfigOrder = null,
    parallelism: ?i64 = null,

    pub const json = .{
        .delay = "Delay",
        .failure_action = "FailureAction",
        .failure_ratio_max = "MaxFailureRatio",
        .monitor = "Monitor",
        .order = "Order",
        .parallelism = "Parallelism",
    };
};

pub const ServiceSpecUpdateConfigFailureAction = enum {
    continue_value,
    pause,
    rollback,
    unrecognized,

    pub const json = .{ .continue_value = "continue", .pause = "pause", .rollback = "rollback" };
};

pub const ServiceSpecUpdateConfigOrder = enum {
    start_first,
    stop_first,
    unrecognized,

    pub const json = .{ .start_first = "start-first", .stop_first = "stop-first" };
};

pub const ServiceUpdateBody = struct {
    endpoint_specification: ?EndpointSpec = null,
    labels: ?[]const EntryType([]const u8) = null,
    mode: ?ServiceUpdateBodyMode = null,
    name: ?[]const u8 = null,
    networks: ?[]const NetworkAttachmentConfig = null,
    rollback_config: ?ServiceUpdateBodyRollbackConfig = null,
    task_template: ?TaskSpec = null,
    update_config: ?ServiceUpdateBodyUpdateConfig = null,

    pub const json = .{
        .endpoint_specification = "EndpointSpec",
        .labels = "Labels",
        .mode = "Mode",
        .name = "Name",
        .networks = "Networks",
        .rollback_config = "RollbackConfig",
        .task_template = "TaskTemplate",
        .update_config = "UpdateConfig",
    };
};

pub const ServiceUpdateBodyMode = struct {
    global: ?Raw = null,
    global_job: ?Raw = null,
    replicated: ?ServiceUpdateBodyModeReplicated = null,
    replicated_job: ?ServiceUpdateBodyModeReplicatedJob = null,

    pub const json = .{
        .global = "Global",
        .global_job = "GlobalJob",
        .replicated = "Replicated",
        .replicated_job = "ReplicatedJob",
    };
};

pub const ServiceUpdateBodyModeReplicated = struct {
    replicas: ?i64 = null,

    pub const json = .{ .replicas = "Replicas" };
};

pub const ServiceUpdateBodyModeReplicatedJob = struct {
    completions_total: ?i64 = null,
    concurrent_max: ?i64 = null,

    pub const json = .{
        .completions_total = "TotalCompletions",
        .concurrent_max = "MaxConcurrent",
    };
};

pub const ServiceUpdateBodyRollbackConfig = struct {
    delay: ?i64 = null,
    failure_action: ?ServiceUpdateBodyRollbackConfigFailureAction = null,
    failure_ratio_max: ?f64 = null,
    monitor: ?i64 = null,
    order: ?ServiceUpdateBodyRollbackConfigOrder = null,
    parallelism: ?i64 = null,

    pub const json = .{
        .delay = "Delay",
        .failure_action = "FailureAction",
        .failure_ratio_max = "MaxFailureRatio",
        .monitor = "Monitor",
        .order = "Order",
        .parallelism = "Parallelism",
    };
};

pub const ServiceUpdateBodyRollbackConfigFailureAction = enum {
    continue_value,
    pause,
    unrecognized,

    pub const json = .{ .continue_value = "continue", .pause = "pause" };
};

pub const ServiceUpdateBodyRollbackConfigOrder = enum {
    start_first,
    stop_first,
    unrecognized,

    pub const json = .{ .start_first = "start-first", .stop_first = "stop-first" };
};

pub const ServiceUpdateBodyUpdateConfig = struct {
    delay: ?i64 = null,
    failure_action: ?ServiceUpdateBodyUpdateConfigFailureAction = null,
    failure_ratio_max: ?f64 = null,
    monitor: ?i64 = null,
    order: ?ServiceUpdateBodyUpdateConfigOrder = null,
    parallelism: ?i64 = null,

    pub const json = .{
        .delay = "Delay",
        .failure_action = "FailureAction",
        .failure_ratio_max = "MaxFailureRatio",
        .monitor = "Monitor",
        .order = "Order",
        .parallelism = "Parallelism",
    };
};

pub const ServiceUpdateBodyUpdateConfigFailureAction = enum {
    continue_value,
    pause,
    rollback,
    unrecognized,

    pub const json = .{ .continue_value = "continue", .pause = "pause", .rollback = "rollback" };
};

pub const ServiceUpdateBodyUpdateConfigOrder = enum {
    start_first,
    stop_first,
    unrecognized,

    pub const json = .{ .start_first = "start-first", .stop_first = "stop-first" };
};

pub const ServiceUpdateResponse = struct {
    warnings: ?[]const []const u8 = null,

    pub const json = .{ .warnings = "Warnings" };
};

pub const ServiceUpdateStatus = struct {
    completed_at: ?[]const u8 = null,
    message: ?[]const u8 = null,
    started_at: ?[]const u8 = null,
    state: ?ServiceUpdateStatusState = null,

    pub const json = .{
        .completed_at = "CompletedAt",
        .message = "Message",
        .started_at = "StartedAt",
        .state = "State",
    };
};

pub const ServiceUpdateStatusState = enum {
    completed,
    paused,
    unrecognized,
    updating,

    pub const json = .{ .completed = "completed", .paused = "paused", .updating = "updating" };
};

pub const SignatureIdentity = struct {
    docker_reference: ?[]const u8 = null,
    error_message: ?[]const u8 = null,
    known_signer: ?KnownSignerIdentity = null,
    name: ?[]const u8 = null,
    signature_type: ?SignatureType = null,
    signer: ?SignerIdentity = null,
    timestamps: ?[]const SignatureTimestamp = null,
    warnings: ?[]const []const u8 = null,

    pub const json = .{
        .docker_reference = "DockerReference",
        .error_message = "Error",
        .known_signer = "KnownSigner",
        .name = "Name",
        .signature_type = "SignatureType",
        .signer = "Signer",
        .timestamps = "Timestamps",
        .warnings = "Warnings",
    };
};

pub const SignatureTimestamp = struct {
    kind: ?SignatureTimestampType = null,
    timestamp: ?[]const u8 = null,
    uri: ?[]const u8 = null,

    pub const json = .{ .kind = "Type", .timestamp = "Timestamp", .uri = "URI" };
};

pub const SignatureTimestampType = enum {
    timestamp_authority,
    tlog,
    unrecognized,

    pub const json = .{ .timestamp_authority = "TimestampAuthority", .tlog = "Tlog" };
};

pub const SignatureType = enum {
    bundle_v0_3,
    simplesigning_v1,
    unrecognized,

    pub const json = .{ .bundle_v0_3 = "bundle-v0.3", .simplesigning_v1 = "simplesigning-v1" };
};

pub const SignerIdentity = struct {
    build_config_digest: ?[]const u8 = null,
    build_config_uri: ?[]const u8 = null,
    build_signer_digest: ?[]const u8 = null,
    build_signer_uri: ?[]const u8 = null,
    build_trigger: ?[]const u8 = null,
    certificate_issuer: ?[]const u8 = null,
    issuer: ?[]const u8 = null,
    run_invocation_uri: ?[]const u8 = null,
    runner_environment: ?[]const u8 = null,
    source_repository_digest: ?[]const u8 = null,
    source_repository_identifier: ?[]const u8 = null,
    source_repository_owner_identifier: ?[]const u8 = null,
    source_repository_owner_uri: ?[]const u8 = null,
    source_repository_reference: ?[]const u8 = null,
    source_repository_uri: ?[]const u8 = null,
    source_repository_visibility_at_signing: ?[]const u8 = null,
    subject_alternative_name: ?[]const u8 = null,

    pub const json = .{
        .build_config_digest = "BuildConfigDigest",
        .build_config_uri = "BuildConfigURI",
        .build_signer_digest = "BuildSignerDigest",
        .build_signer_uri = "BuildSignerURI",
        .build_trigger = "BuildTrigger",
        .certificate_issuer = "CertificateIssuer",
        .issuer = "Issuer",
        .run_invocation_uri = "RunInvocationURI",
        .runner_environment = "RunnerEnvironment",
        .source_repository_digest = "SourceRepositoryDigest",
        .source_repository_identifier = "SourceRepositoryIdentifier",
        .source_repository_owner_identifier = "SourceRepositoryOwnerIdentifier",
        .source_repository_owner_uri = "SourceRepositoryOwnerURI",
        .source_repository_reference = "SourceRepositoryRef",
        .source_repository_uri = "SourceRepositoryURI",
        .source_repository_visibility_at_signing = "SourceRepositoryVisibilityAtSigning",
        .subject_alternative_name = "SubjectAlternativeName",
    };
};

pub const Storage = struct {
    root_filesystem: ?RootFSStorage = null,

    pub const json = .{ .root_filesystem = "RootFS" };
};

pub const SubnetStatus = struct {
    dynamic_ips_available: ?u64 = null,
    ips_in_use: ?u64 = null,

    pub const json = .{ .dynamic_ips_available = "DynamicIPsAvailable", .ips_in_use = "IPsInUse" };
};

pub const Swarm = struct {
    created_at: ?[]const u8 = null,
    data_path_port: ?u32 = null,
    default_address_pool: ?[]const []const u8 = null,
    id: ?[]const u8 = null,
    join_tokens: ?JoinTokens = null,
    root_rotation_in_progress: ?bool = null,
    specification: ?SwarmSpec = null,
    subnet_size: ?u32 = null,
    tls_information: ?TLSInfo = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .created_at = "CreatedAt",
        .data_path_port = "DataPathPort",
        .default_address_pool = "DefaultAddrPool",
        .id = "ID",
        .join_tokens = "JoinTokens",
        .root_rotation_in_progress = "RootRotationInProgress",
        .specification = "Spec",
        .subnet_size = "SubnetSize",
        .tls_information = "TLSInfo",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const SwarmInfo = struct {
    cluster: ?ClusterInfo = null,
    control_available: ?bool = null,
    error_message: ?[]const u8 = null,
    local_node_state: ?LocalNodeState = null,
    managers: ?i64 = null,
    node_address: ?[]const u8 = null,
    node_id: ?[]const u8 = null,
    nodes: ?i64 = null,
    remote_managers: ?[]const PeerNode = null,

    pub const json = .{
        .cluster = "Cluster",
        .control_available = "ControlAvailable",
        .error_message = "Error",
        .local_node_state = "LocalNodeState",
        .managers = "Managers",
        .node_address = "NodeAddr",
        .node_id = "NodeID",
        .nodes = "Nodes",
        .remote_managers = "RemoteManagers",
    };
};

pub const SwarmInitRequest = struct {
    advertise_address: ?[]const u8 = null,
    data_path_address: ?[]const u8 = null,
    data_path_port: ?u32 = null,
    default_address_pool: ?[]const []const u8 = null,
    force_new_cluster: ?bool = null,
    listen_address: ?[]const u8 = null,
    specification: ?SwarmSpec = null,
    subnet_size: ?u32 = null,

    pub const json = .{
        .advertise_address = "AdvertiseAddr",
        .data_path_address = "DataPathAddr",
        .data_path_port = "DataPathPort",
        .default_address_pool = "DefaultAddrPool",
        .force_new_cluster = "ForceNewCluster",
        .listen_address = "ListenAddr",
        .specification = "Spec",
        .subnet_size = "SubnetSize",
    };
};

pub const SwarmJoinRequest = struct {
    advertise_address: ?[]const u8 = null,
    data_path_address: ?[]const u8 = null,
    join_token: ?[]const u8 = null,
    listen_address: ?[]const u8 = null,
    remote_addrs: ?[]const []const u8 = null,

    pub const json = .{
        .advertise_address = "AdvertiseAddr",
        .data_path_address = "DataPathAddr",
        .join_token = "JoinToken",
        .listen_address = "ListenAddr",
        .remote_addrs = "RemoteAddrs",
    };
};

pub const SwarmSpec = struct {
    ca_config: ?SwarmSpecCAConfig = null,
    dispatcher: ?SwarmSpecDispatcher = null,
    encryption_config: ?SwarmSpecEncryptionConfig = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    orchestration: ?SwarmSpecOrchestration = null,
    raft: ?SwarmSpecRaft = null,
    task_defaults: ?SwarmSpecTaskDefaults = null,

    pub const json = .{
        .ca_config = "CAConfig",
        .dispatcher = "Dispatcher",
        .encryption_config = "EncryptionConfig",
        .labels = "Labels",
        .name = "Name",
        .orchestration = "Orchestration",
        .raft = "Raft",
        .task_defaults = "TaskDefaults",
    };
};

pub const SwarmSpecCAConfig = struct {
    external_cas: ?[]const SwarmSpecCAConfigExternalCAsItem = null,
    force_rotate: ?u64 = null,
    node_cert_expiry: ?i64 = null,
    signing_ca_cert: ?[]const u8 = null,
    signing_ca_key: ?[]const u8 = null,

    pub const json = .{
        .external_cas = "ExternalCAs",
        .force_rotate = "ForceRotate",
        .node_cert_expiry = "NodeCertExpiry",
        .signing_ca_cert = "SigningCACert",
        .signing_ca_key = "SigningCAKey",
    };
};

pub const SwarmSpecCAConfigExternalCAsItem = struct {
    ca_cert: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,
    protocol: ?SwarmSpecCAConfigExternalCAsItemProtocol = null,
    url: ?[]const u8 = null,

    pub const json = .{
        .ca_cert = "CACert",
        .options = "Options",
        .protocol = "Protocol",
        .url = "URL",
    };
};

pub const SwarmSpecCAConfigExternalCAsItemProtocol = enum {
    cfssl,
    unrecognized,

    pub const json = .{ .cfssl = "cfssl" };
};

pub const SwarmSpecDispatcher = struct {
    heartbeat_period: ?i64 = null,

    pub const json = .{ .heartbeat_period = "HeartbeatPeriod" };
};

pub const SwarmSpecEncryptionConfig = struct {
    auto_lock_managers: ?bool = null,

    pub const json = .{ .auto_lock_managers = "AutoLockManagers" };
};

pub const SwarmSpecOrchestration = struct {
    task_history_retention_limit: ?i64 = null,

    pub const json = .{ .task_history_retention_limit = "TaskHistoryRetentionLimit" };
};

pub const SwarmSpecRaft = struct {
    election_tick: ?i64 = null,
    heartbeat_tick: ?i64 = null,
    keep_old_snapshots: ?u64 = null,
    log_entries_for_slow_followers: ?u64 = null,
    snapshot_interval: ?u64 = null,

    pub const json = .{
        .election_tick = "ElectionTick",
        .heartbeat_tick = "HeartbeatTick",
        .keep_old_snapshots = "KeepOldSnapshots",
        .log_entries_for_slow_followers = "LogEntriesForSlowFollowers",
        .snapshot_interval = "SnapshotInterval",
    };
};

pub const SwarmSpecTaskDefaults = struct {
    log_driver: ?SwarmSpecTaskDefaultsLogDriver = null,

    pub const json = .{ .log_driver = "LogDriver" };
};

pub const SwarmSpecTaskDefaultsLogDriver = struct {
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .name = "Name", .options = "Options" };
};

pub const SwarmUnlockRequest = struct {
    unlock_key: ?[]const u8 = null,

    pub const json = .{ .unlock_key = "UnlockKey" };
};

pub const SystemDataUsageResponse = struct {
    build_cache_usage: ?BuildCacheDiskUsage = null,
    container_usage: ?ContainersDiskUsage = null,
    image_usage: ?ImagesDiskUsage = null,
    volume_usage: ?VolumesDiskUsage = null,

    pub const json = .{
        .build_cache_usage = "BuildCacheUsage",
        .container_usage = "ContainerUsage",
        .image_usage = "ImageUsage",
        .volume_usage = "VolumeUsage",
    };
};

pub const SystemInfo = struct {
    architecture: ?[]const u8 = null,
    cdi_specification_directories: ?[]const []const u8 = null,
    cgroup_driver: ?SystemInfoCgroupDriver = null,
    cgroup_version: ?SystemInfoCgroupVersion = null,
    containerd: ?ContainerdInfo = null,
    containerd_commit: ?Commit = null,
    containers: ?i64 = null,
    containers_paused: ?i64 = null,
    containers_running: ?i64 = null,
    containers_stopped: ?i64 = null,
    cpu_cfs_period: ?bool = null,
    cpu_cfs_quota: ?bool = null,
    cpu_count: ?i64 = null,
    cpu_set: ?bool = null,
    cpu_shares: ?bool = null,
    debug: ?bool = null,
    default_address_pools: ?[]const SystemInfoDefaultAddressPoolsItem = null,
    default_runtime: ?[]const u8 = null,
    discovered_devices: ?[]const DeviceInfo = null,
    docker_root_directory: ?[]const u8 = null,
    driver: ?[]const u8 = null,
    driver_status: ?[]const []const []const u8 = null,
    event_listener_count: ?i64 = null,
    experimental_build: ?bool = null,
    file_descriptor_count: ?i64 = null,
    firewall_backend: ?FirewallInfo = null,
    generic_resources: ?[]const SystemInfoGenericResourcesItem = null,
    goroutine_count: ?i64 = null,
    http_proxy: ?[]const u8 = null,
    https_proxy: ?[]const u8 = null,
    id: ?[]const u8 = null,
    images: ?i64 = null,
    index_server_address: ?[]const u8 = null,
    initializer_binary: ?[]const u8 = null,
    initializer_commit: ?Commit = null,
    ipv4_forwarding: ?bool = null,
    isolation: ?SystemInfoIsolation = null,
    kernel_version: ?[]const u8 = null,
    labels: ?[]const []const u8 = null,
    live_restore_enabled: ?bool = null,
    logging_driver: ?[]const u8 = null,
    memory_limit: ?bool = null,
    memory_total: ?i64 = null,
    name: ?[]const u8 = null,
    no_proxy: ?[]const u8 = null,
    nri: ?NRIInfo = null,
    oom_kill_disable: ?bool = null,
    operating_system: ?[]const u8 = null,
    os_type: ?[]const u8 = null,
    os_version: ?[]const u8 = null,
    pids_limit: ?bool = null,
    plugins: ?PluginsInfo = null,
    product_license: ?[]const u8 = null,
    registry_config: ?RegistryServiceConfig = null,
    runc_commit: ?Commit = null,
    runtimes: ?[]const EntryType(Runtime) = null,
    security_options: ?[]const []const u8 = null,
    server_version: ?[]const u8 = null,
    swap_limit: ?bool = null,
    swarm: ?SwarmInfo = null,
    system_time: ?[]const u8 = null,
    warnings: ?[]const []const u8 = null,

    pub const json = .{
        .architecture = "Architecture",
        .cdi_specification_directories = "CDISpecDirs",
        .cgroup_driver = "CgroupDriver",
        .cgroup_version = "CgroupVersion",
        .containerd = "Containerd",
        .containerd_commit = "ContainerdCommit",
        .containers = "Containers",
        .containers_paused = "ContainersPaused",
        .containers_running = "ContainersRunning",
        .containers_stopped = "ContainersStopped",
        .cpu_cfs_period = "CpuCfsPeriod",
        .cpu_cfs_quota = "CpuCfsQuota",
        .cpu_count = "NCPU",
        .cpu_set = "CPUSet",
        .cpu_shares = "CPUShares",
        .debug = "Debug",
        .default_address_pools = "DefaultAddressPools",
        .default_runtime = "DefaultRuntime",
        .discovered_devices = "DiscoveredDevices",
        .docker_root_directory = "DockerRootDir",
        .driver = "Driver",
        .driver_status = "DriverStatus",
        .event_listener_count = "NEventsListener",
        .experimental_build = "ExperimentalBuild",
        .file_descriptor_count = "NFd",
        .firewall_backend = "FirewallBackend",
        .generic_resources = "GenericResources",
        .goroutine_count = "NGoroutines",
        .http_proxy = "HttpProxy",
        .https_proxy = "HttpsProxy",
        .id = "ID",
        .images = "Images",
        .index_server_address = "IndexServerAddress",
        .initializer_binary = "InitBinary",
        .initializer_commit = "InitCommit",
        .ipv4_forwarding = "IPv4Forwarding",
        .isolation = "Isolation",
        .kernel_version = "KernelVersion",
        .labels = "Labels",
        .live_restore_enabled = "LiveRestoreEnabled",
        .logging_driver = "LoggingDriver",
        .memory_limit = "MemoryLimit",
        .memory_total = "MemTotal",
        .name = "Name",
        .no_proxy = "NoProxy",
        .nri = "NRI",
        .oom_kill_disable = "OomKillDisable",
        .operating_system = "OperatingSystem",
        .os_type = "OSType",
        .os_version = "OSVersion",
        .pids_limit = "PidsLimit",
        .plugins = "Plugins",
        .product_license = "ProductLicense",
        .registry_config = "RegistryConfig",
        .runc_commit = "RuncCommit",
        .runtimes = "Runtimes",
        .security_options = "SecurityOptions",
        .server_version = "ServerVersion",
        .swap_limit = "SwapLimit",
        .swarm = "Swarm",
        .system_time = "SystemTime",
        .warnings = "Warnings",
    };
};

pub const SystemInfoCgroupDriver = enum {
    cgroupfs,
    none,
    systemd,
    unrecognized,

    pub const json = .{ .cgroupfs = "cgroupfs", .none = "none", .systemd = "systemd" };
};

pub const SystemInfoCgroupVersion = enum {
    unrecognized,
    version_1,
    version_2,

    pub const json = .{ .version_1 = "1", .version_2 = "2" };
};

pub const SystemInfoDefaultAddressPoolsItem = struct {
    base: ?[]const u8 = null,
    size: ?i64 = null,

    pub const json = .{ .base = "Base", .size = "Size" };
};

pub const SystemInfoGenericResourcesItem = struct {
    discrete_resource_specification: ?SystemInfoGenericResourcesItemDiscreteResourceSpec = null,
    named_resource_specification: ?SystemInfoGenericResourcesItemNamedResourceSpec = null,

    pub const json = .{
        .discrete_resource_specification = "DiscreteResourceSpec",
        .named_resource_specification = "NamedResourceSpec",
    };
};

pub const SystemInfoGenericResourcesItemDiscreteResourceSpec = struct {
    kind: ?[]const u8 = null,
    value: ?i64 = null,

    pub const json = .{ .kind = "Kind", .value = "Value" };
};

pub const SystemInfoGenericResourcesItemNamedResourceSpec = struct {
    kind: ?[]const u8 = null,
    value: ?[]const u8 = null,

    pub const json = .{ .kind = "Kind", .value = "Value" };
};

pub const SystemInfoIsolation = enum {
    default,
    empty,
    hyperv,
    process,
    unrecognized,

    pub const json = .{
        .default = "default",
        .empty = "",
        .hyperv = "hyperv",
        .process = "process",
    };
};

pub const SystemVersion = struct {
    api_version: ?[]const u8 = null,
    api_version_min: ?[]const u8 = null,
    architecture: ?[]const u8 = null,
    build_time: ?[]const u8 = null,
    components: ?[]const SystemVersionComponentsItem = null,
    experimental: ?bool = null,
    git_commit: ?[]const u8 = null,
    go_version: ?[]const u8 = null,
    kernel_version: ?[]const u8 = null,
    os: ?[]const u8 = null,
    platform: ?SystemVersionPlatform = null,
    version: ?[]const u8 = null,

    pub const json = .{
        .api_version = "ApiVersion",
        .api_version_min = "MinAPIVersion",
        .architecture = "Arch",
        .build_time = "BuildTime",
        .components = "Components",
        .experimental = "Experimental",
        .git_commit = "GitCommit",
        .go_version = "GoVersion",
        .kernel_version = "KernelVersion",
        .os = "Os",
        .platform = "Platform",
        .version = "Version",
    };
};

pub const SystemVersionComponentsItem = struct {
    details: ?Raw = null,
    name: ?[]const u8 = null,
    version: ?[]const u8 = null,

    pub const json = .{ .details = "Details", .name = "Name", .version = "Version" };
};

pub const SystemVersionPlatform = struct {
    name: ?[]const u8 = null,

    pub const json = .{ .name = "Name" };
};

pub const TLSInfo = struct {
    cert_issuer_public_key: ?[]const u8 = null,
    cert_issuer_subject: ?[]const u8 = null,
    trust_root: ?[]const u8 = null,

    pub const json = .{
        .cert_issuer_public_key = "CertIssuerPublicKey",
        .cert_issuer_subject = "CertIssuerSubject",
        .trust_root = "TrustRoot",
    };
};

pub const Task = struct {
    assigned_generic_resources: ?[]const TaskAssignedGenericResourcesItem = null,
    created_at: ?[]const u8 = null,
    desired_state: ?TaskState = null,
    id: ?[]const u8 = null,
    job_iteration: ?ObjectVersion = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,
    networks_attachments: ?[]const NetworkAttachment = null,
    node_id: ?[]const u8 = null,
    service_id: ?[]const u8 = null,
    slot: ?i64 = null,
    specification: ?TaskSpec = null,
    status: ?TaskStatus = null,
    updated_at: ?[]const u8 = null,
    version: ?ObjectVersion = null,

    pub const json = .{
        .assigned_generic_resources = "AssignedGenericResources",
        .created_at = "CreatedAt",
        .desired_state = "DesiredState",
        .id = "ID",
        .job_iteration = "JobIteration",
        .labels = "Labels",
        .name = "Name",
        .networks_attachments = "NetworksAttachments",
        .node_id = "NodeID",
        .service_id = "ServiceID",
        .slot = "Slot",
        .specification = "Spec",
        .status = "Status",
        .updated_at = "UpdatedAt",
        .version = "Version",
    };
};

pub const TaskAssignedGenericResourcesItem = struct {
    discrete_resource_specification: ?TaskAssignedGenericResourcesItemDiscreteResourceSpec = null,
    named_resource_specification: ?TaskAssignedGenericResourcesItemNamedResourceSpec = null,

    pub const json = .{
        .discrete_resource_specification = "DiscreteResourceSpec",
        .named_resource_specification = "NamedResourceSpec",
    };
};

pub const TaskAssignedGenericResourcesItemDiscreteResourceSpec = struct {
    kind: ?[]const u8 = null,
    value: ?i64 = null,

    pub const json = .{ .kind = "Kind", .value = "Value" };
};

pub const TaskAssignedGenericResourcesItemNamedResourceSpec = struct {
    kind: ?[]const u8 = null,
    value: ?[]const u8 = null,

    pub const json = .{ .kind = "Kind", .value = "Value" };
};

pub const TaskSpec = struct {
    container_specification: ?TaskSpecContainerSpec = null,
    force_update: ?u64 = null,
    log_driver: ?TaskSpecLogDriver = null,
    network_attachment_specification: ?TaskSpecNetworkAttachmentSpec = null,
    networks: ?[]const NetworkAttachmentConfig = null,
    placement: ?TaskSpecPlacement = null,
    plugin_specification: ?TaskSpecPluginSpec = null,
    resources: ?TaskSpecResources = null,
    restart_policy: ?TaskSpecRestartPolicy = null,
    runtime: ?[]const u8 = null,

    pub const json = .{
        .container_specification = "ContainerSpec",
        .force_update = "ForceUpdate",
        .log_driver = "LogDriver",
        .network_attachment_specification = "NetworkAttachmentSpec",
        .networks = "Networks",
        .placement = "Placement",
        .plugin_specification = "PluginSpec",
        .resources = "Resources",
        .restart_policy = "RestartPolicy",
        .runtime = "Runtime",
    };
};

pub const TaskSpecContainerSpec = struct {
    arguments: ?[]const []const u8 = null,
    capability_add: ?[]const []const u8 = null,
    capability_drop: ?[]const []const u8 = null,
    command: ?[]const []const u8 = null,
    configs: ?[]const TaskSpecContainerSpecConfigsItem = null,
    directory: ?[]const u8 = null,
    dns_config: ?TaskSpecContainerSpecDNSConfig = null,
    environment: ?[]const []const u8 = null,
    groups: ?[]const []const u8 = null,
    healthcheck: ?HealthConfig = null,
    hostname: ?[]const u8 = null,
    hosts: ?[]const []const u8 = null,
    image: ?[]const u8 = null,
    initializer: ?bool = null,
    isolation: ?TaskSpecContainerSpecIsolation = null,
    labels: ?[]const EntryType([]const u8) = null,
    mounts: ?[]const Mount = null,
    oom_score_adjustment: ?i64 = null,
    open_stdin: ?bool = null,
    privileges: ?TaskSpecContainerSpecPrivileges = null,
    read_only: ?bool = null,
    secrets: ?[]const TaskSpecContainerSpecSecretsItem = null,
    stop_grace_period: ?i64 = null,
    stop_signal: ?[]const u8 = null,
    sysctls: ?[]const EntryType([]const u8) = null,
    tty: ?bool = null,
    ulimits: ?[]const TaskSpecContainerSpecUlimitsItem = null,
    user: ?[]const u8 = null,

    pub const json = .{
        .arguments = "Args",
        .capability_add = "CapabilityAdd",
        .capability_drop = "CapabilityDrop",
        .command = "Command",
        .configs = "Configs",
        .directory = "Dir",
        .dns_config = "DNSConfig",
        .environment = "Env",
        .groups = "Groups",
        .healthcheck = "Healthcheck",
        .hostname = "Hostname",
        .hosts = "Hosts",
        .image = "Image",
        .initializer = "Init",
        .isolation = "Isolation",
        .labels = "Labels",
        .mounts = "Mounts",
        .oom_score_adjustment = "OomScoreAdj",
        .open_stdin = "OpenStdin",
        .privileges = "Privileges",
        .read_only = "ReadOnly",
        .secrets = "Secrets",
        .stop_grace_period = "StopGracePeriod",
        .stop_signal = "StopSignal",
        .sysctls = "Sysctls",
        .tty = "TTY",
        .ulimits = "Ulimits",
        .user = "User",
    };
};

pub const TaskSpecContainerSpecConfigsItem = struct {
    config_id: ?[]const u8 = null,
    config_name: ?[]const u8 = null,
    file: ?TaskSpecContainerSpecConfigsItemFile = null,
    runtime: ?Raw = null,

    pub const json = .{
        .config_id = "ConfigID",
        .config_name = "ConfigName",
        .file = "File",
        .runtime = "Runtime",
    };
};

pub const TaskSpecContainerSpecConfigsItemFile = struct {
    gid: ?[]const u8 = null,
    mode: ?u32 = null,
    name: ?[]const u8 = null,
    uid: ?[]const u8 = null,

    pub const json = .{ .gid = "GID", .mode = "Mode", .name = "Name", .uid = "UID" };
};

pub const TaskSpecContainerSpecDNSConfig = struct {
    nameservers: ?[]const []const u8 = null,
    options: ?[]const []const u8 = null,
    search: ?[]const []const u8 = null,

    pub const json = .{ .nameservers = "Nameservers", .options = "Options", .search = "Search" };
};

pub const TaskSpecContainerSpecIsolation = enum {
    default,
    empty,
    hyperv,
    process,
    unrecognized,

    pub const json = .{
        .default = "default",
        .empty = "",
        .hyperv = "hyperv",
        .process = "process",
    };
};

pub const TaskSpecContainerSpecPrivileges = struct {
    app_armor: ?TaskSpecContainerSpecPrivilegesAppArmor = null,
    credential_specification: ?TaskSpecContainerSpecPrivilegesCredentialSpec = null,
    no_new_privileges: ?bool = null,
    se_linux_context: ?TaskSpecContainerSpecPrivilegesSELinuxContext = null,
    seccomp: ?TaskSpecContainerSpecPrivilegesSeccomp = null,

    pub const json = .{
        .app_armor = "AppArmor",
        .credential_specification = "CredentialSpec",
        .no_new_privileges = "NoNewPrivileges",
        .se_linux_context = "SELinuxContext",
        .seccomp = "Seccomp",
    };
};

pub const TaskSpecContainerSpecPrivilegesAppArmor = struct {
    mode: ?TaskSpecContainerSpecPrivilegesAppArmorMode = null,

    pub const json = .{ .mode = "Mode" };
};

pub const TaskSpecContainerSpecPrivilegesAppArmorMode = enum {
    default,
    disabled,
    unrecognized,

    pub const json = .{ .default = "default", .disabled = "disabled" };
};

pub const TaskSpecContainerSpecPrivilegesCredentialSpec = struct {
    config: ?[]const u8 = null,
    file: ?[]const u8 = null,
    registry: ?[]const u8 = null,

    pub const json = .{ .config = "Config", .file = "File", .registry = "Registry" };
};

pub const TaskSpecContainerSpecPrivilegesSELinuxContext = struct {
    disable: ?bool = null,
    kind: ?[]const u8 = null,
    level: ?[]const u8 = null,
    role: ?[]const u8 = null,
    user: ?[]const u8 = null,

    pub const json = .{
        .disable = "Disable",
        .kind = "Type",
        .level = "Level",
        .role = "Role",
        .user = "User",
    };
};

pub const TaskSpecContainerSpecPrivilegesSeccomp = struct {
    mode: ?TaskSpecContainerSpecPrivilegesSeccompMode = null,
    profile: ?[]const u8 = null,

    pub const json = .{ .mode = "Mode", .profile = "Profile" };
};

pub const TaskSpecContainerSpecPrivilegesSeccompMode = enum {
    custom,
    default,
    unconfined,
    unrecognized,

    pub const json = .{ .custom = "custom", .default = "default", .unconfined = "unconfined" };
};

pub const TaskSpecContainerSpecSecretsItem = struct {
    file: ?TaskSpecContainerSpecSecretsItemFile = null,
    secret_id: ?[]const u8 = null,
    secret_name: ?[]const u8 = null,

    pub const json = .{ .file = "File", .secret_id = "SecretID", .secret_name = "SecretName" };
};

pub const TaskSpecContainerSpecSecretsItemFile = struct {
    gid: ?[]const u8 = null,
    mode: ?u32 = null,
    name: ?[]const u8 = null,
    uid: ?[]const u8 = null,

    pub const json = .{ .gid = "GID", .mode = "Mode", .name = "Name", .uid = "UID" };
};

pub const TaskSpecContainerSpecUlimitsItem = struct {
    hard: ?i64 = null,
    name: ?[]const u8 = null,
    soft: ?i64 = null,

    pub const json = .{ .hard = "Hard", .name = "Name", .soft = "Soft" };
};

pub const TaskSpecLogDriver = struct {
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .name = "Name", .options = "Options" };
};

pub const TaskSpecNetworkAttachmentSpec = struct {
    container_id: ?[]const u8 = null,

    pub const json = .{ .container_id = "ContainerID" };
};

pub const TaskSpecPlacement = struct {
    constraints: ?[]const []const u8 = null,
    platforms: ?[]const Platform = null,
    preferences: ?[]const TaskSpecPlacementPreferencesItem = null,
    replicas_max: ?i64 = null,

    pub const json = .{
        .constraints = "Constraints",
        .platforms = "Platforms",
        .preferences = "Preferences",
        .replicas_max = "MaxReplicas",
    };
};

pub const TaskSpecPlacementPreferencesItem = struct {
    spread: ?TaskSpecPlacementPreferencesItemSpread = null,

    pub const json = .{ .spread = "Spread" };
};

pub const TaskSpecPlacementPreferencesItemSpread = struct {
    spread_descriptor: ?[]const u8 = null,

    pub const json = .{ .spread_descriptor = "SpreadDescriptor" };
};

pub const TaskSpecPluginSpec = struct {
    disabled: ?bool = null,
    name: ?[]const u8 = null,
    plugin_privilege: ?[]const PluginPrivilege = null,
    remote: ?[]const u8 = null,

    pub const json = .{
        .disabled = "Disabled",
        .name = "Name",
        .plugin_privilege = "PluginPrivilege",
        .remote = "Remote",
    };
};

pub const TaskSpecResources = struct {
    limits: ?Limit = null,
    memory_swappiness: ?i64 = null,
    reservations: ?ResourceObject = null,
    swap_bytes: ?i64 = null,

    pub const json = .{
        .limits = "Limits",
        .memory_swappiness = "MemorySwappiness",
        .reservations = "Reservations",
        .swap_bytes = "SwapBytes",
    };
};

pub const TaskSpecRestartPolicy = struct {
    attempts_max: ?i64 = null,
    condition: ?TaskSpecRestartPolicyCondition = null,
    delay: ?i64 = null,
    window: ?i64 = null,

    pub const json = .{
        .attempts_max = "MaxAttempts",
        .condition = "Condition",
        .delay = "Delay",
        .window = "Window",
    };
};

pub const TaskSpecRestartPolicyCondition = enum {
    any,
    none,
    on_failure,
    unrecognized,

    pub const json = .{ .any = "any", .none = "none", .on_failure = "on-failure" };
};

pub const TaskState = enum {
    accepted,
    allocated,
    assigned,
    complete,
    failed,
    new,
    orphaned,
    pending,
    preparing,
    ready,
    rejected,
    remove,
    running,
    shutdown,
    starting,
    unrecognized,

    pub const json = .{
        .accepted = "accepted",
        .allocated = "allocated",
        .assigned = "assigned",
        .complete = "complete",
        .failed = "failed",
        .new = "new",
        .orphaned = "orphaned",
        .pending = "pending",
        .preparing = "preparing",
        .ready = "ready",
        .rejected = "rejected",
        .remove = "remove",
        .running = "running",
        .shutdown = "shutdown",
        .starting = "starting",
    };
};

pub const TaskStatus = struct {
    container_status: ?ContainerStatus = null,
    error_message: ?[]const u8 = null,
    message: ?[]const u8 = null,
    port_status: ?PortStatus = null,
    state: ?TaskState = null,
    timestamp: ?[]const u8 = null,

    pub const json = .{
        .container_status = "ContainerStatus",
        .error_message = "Err",
        .message = "Message",
        .port_status = "PortStatus",
        .state = "State",
        .timestamp = "Timestamp",
    };
};

pub const ThrottleDevice = struct {
    path: ?[]const u8 = null,
    rate: ?i64 = null,

    pub const json = .{ .path = "Path", .rate = "Rate" };
};

pub const Topology = struct {
    segments: ?[]const EntryType([]const u8) = null,

    pub const json = .{ .segments = "Segments" };
};

pub const UnlockKeyResponse = struct {
    unlock_key: ?[]const u8 = null,

    pub const json = .{ .unlock_key = "UnlockKey" };
};

pub const Volume = struct {
    cluster_volume: ?ClusterVolume = null,
    created_at: ?[]const u8 = null,
    driver: ?[]const u8 = null,
    labels: ?[]const EntryType([]const u8) = null,
    mountpoint: ?[]const u8 = null,
    name: ?[]const u8 = null,
    options: ?[]const EntryType([]const u8) = null,
    scope: ?VolumeScope = null,
    status: ?[]const EntryType(Raw) = null,
    usage_data: ?VolumeUsageData = null,

    pub const json = .{
        .cluster_volume = "ClusterVolume",
        .created_at = "CreatedAt",
        .driver = "Driver",
        .labels = "Labels",
        .mountpoint = "Mountpoint",
        .name = "Name",
        .options = "Options",
        .scope = "Scope",
        .status = "Status",
        .usage_data = "UsageData",
    };
};

pub const VolumeCreateRequest = struct {
    cluster_volume_specification: ?ClusterVolumeSpec = null,
    driver: ?[]const u8 = null,
    driver_options: ?[]const EntryType([]const u8) = null,
    labels: ?[]const EntryType([]const u8) = null,
    name: ?[]const u8 = null,

    pub const json = .{
        .cluster_volume_specification = "ClusterVolumeSpec",
        .driver = "Driver",
        .driver_options = "DriverOpts",
        .labels = "Labels",
        .name = "Name",
    };
};

pub const VolumeListResponse = struct {
    volumes: ?[]const Volume = null,
    warnings: ?[]const []const u8 = null,

    pub const json = .{ .volumes = "Volumes", .warnings = "Warnings" };
};

pub const VolumePruneResponse = struct {
    space_reclaimed: ?i64 = null,
    volumes_deleted: ?[]const []const u8 = null,

    pub const json = .{ .space_reclaimed = "SpaceReclaimed", .volumes_deleted = "VolumesDeleted" };
};

pub const VolumeScope = enum {
    global,
    local,
    unrecognized,

    pub const json = .{ .global = "global", .local = "local" };
};

pub const VolumeUpdateBody = struct {
    specification: ?ClusterVolumeSpec = null,

    pub const json = .{ .specification = "Spec" };
};

pub const VolumeUsageData = struct {
    reference_count: ?i64 = null,
    size: ?i64 = null,

    pub const json = .{ .reference_count = "RefCount", .size = "Size" };
};

pub const VolumesDiskUsage = struct {
    active_count: ?i64 = null,
    count_total: ?i64 = null,
    items: ?[]const Volume = null,
    reclaimable: ?i64 = null,
    size_total: ?i64 = null,

    pub const json = .{
        .active_count = "ActiveCount",
        .count_total = "TotalCount",
        .items = "Items",
        .reclaimable = "Reclaimable",
        .size_total = "TotalSize",
    };
};
