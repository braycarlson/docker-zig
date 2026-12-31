const std = @import("std");

const docker = @import("docker");

const assert = std.debug.assert;

pub fn main(init: std.process.Init) !void {
    assert(init.minimal.args.vector.len < std.math.maxInt(u32));

    const environment = init.environ_map;

    const home = environment.get("HOME") orelse environment.get("USERPROFILE") orelse {
        return error.HomeMissing;
    };

    const settings: docker.Settings = .{
        .docker_host = environment.get("DOCKER_HOST"),
        .home = home,
    };

    const client = try init.gpa.create(docker.Client);
    defer init.gpa.destroy(client);

    try client.init(init.io, &settings);
    try docker.negotiate(client);

    var daemon: docker.model.SystemVersion = undefined;

    try docker.api.system_version(client, &daemon);

    std.debug.print("docker {s}, API {s}\n", .{
        daemon.version orelse "unknown",
        daemon.api_version orelse "unknown",
    });

    assert(client.phase == .idle);
}
