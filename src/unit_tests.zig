const std = @import("std");

const assert = std.debug.assert;

comptime {
    _ = @import("api.zig");
    _ = @import("client.zig");
    _ = @import("client_test.zig");
    _ = @import("docker.zig");
    _ = @import("generator/emit.zig");
    _ = @import("generator/main.zig");
    _ = @import("generator/naming.zig");
    _ = @import("generator/schema.zig");
    _ = @import("host.zig");
    _ = @import("http.zig");
    _ = @import("model.zig");
    _ = @import("platform.zig");
    _ = @import("query.zig");
    _ = @import("stream.zig");
    _ = @import("tidy.zig");
    _ = @import("transport.zig");
}

test "every operation and every model declaration compiles" {
    const api = @import("api.zig");

    comptime assert(@hasDecl(api, "container_list"));
    comptime assert(@hasDecl(@import("model.zig"), "ContainerSummary"));

    const docker = @import("docker.zig");

    std.testing.refAllDecls(api);
    std.testing.refAllDecls(@import("model.zig"));
    std.testing.refAllDecls(docker);
    std.testing.refAllDecls(docker.Frame);
    std.testing.refAllDecls(docker.Upload);
    std.testing.refAllDecls(docker.WebSocket);
    std.testing.refAllDecls(docker.limits);
}
