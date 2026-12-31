const std = @import("std");

const client_module = @import("client.zig");
const host_module = @import("host.zig");
const json_module = @import("json");
const stream_module = @import("stream.zig");

const assert = std.debug.assert;

pub const api = @import("api.zig");
pub const model = @import("model.zig");

pub const ByteStream = stream_module.ByteStream;
pub const CapacityError = client_module.CapacityError;
pub const Client = client_module.Client;
pub const DaemonError = client_module.DaemonError;
pub const Diagnostic = client_module.Diagnostic;
pub const Empty = json_module.Empty;
pub const EntryType = json_module.EntryType;
pub const Error = client_module.Error;
pub const Frame = stream_module.Frame;
pub const FrameStream = stream_module.FrameStream;
pub const Hijack = stream_module.Hijack;
pub const Host = host_module.Host;
pub const MessageStreamType = stream_module.MessageStreamType;
pub const PathStat = client_module.PathStat;
pub const Ping = client_module.Ping;
pub const Position = json_module.Position;
pub const Raw = json_module.Raw;
pub const Settings = host_module.Settings;
pub const SettingsError = client_module.SettingsError;
pub const TransportError = client_module.TransportError;
pub const Upload = client_module.Upload;
pub const WebSocket = stream_module.WebSocket;

pub const api_version_default = client_module.api_version_default;
pub const api_version_min = client_module.api_version_min;
pub const version = client_module.version;

pub const limits = struct {
    pub const body_request_bytes_max: u32 = client_module.body_request_bytes_max;
    pub const body_response_bytes_max: u32 = client_module.body_response_bytes_max;
    pub const diagnostic_bytes_max: u32 = client_module.diagnostic_bytes_max;
    pub const message_bytes_max: u32 = client_module.message_bytes_max;
    pub const region_bytes_max: u32 = client_module.region_bytes_max;

    pub const registry_configuration_count_max: u32 =
        client_module.registry_configuration_count_max;
};

pub fn negotiate(client: *Client) Error!void {
    assert(client.phase == .idle);

    var ping: Ping = undefined;

    try api.system_ping(client, &ping);
    try client.version_negotiate(&ping);

    assert(client.phase == .idle);
}
