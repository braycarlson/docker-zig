const std = @import("std");
const builtin = @import("builtin");

const assert = std.debug.assert;

pub const host_default = switch (builtin.target.os.tag) {
    .windows => "npipe:////./pipe/docker_engine",
    else => "unix:///var/run/docker.sock",
};

pub const pipe_write_close = switch (builtin.target.os.tag) {
    .windows => pipe_write_close_windows,
    else => pipe_write_close_unsupported,
};

comptime {
    assert(host_default.len > "unix://".len);
}

fn pipe_write_close_windows(file: *const std.Io.File) error{WriteFailed}!void {
    comptime assert(builtin.target.os.tag == .windows);

    const windows = std.os.windows;

    assert(file.handle != windows.INVALID_HANDLE_VALUE);

    var status_block: windows.IO_STATUS_BLOCK = undefined;
    const empty: [1]u8 = .{0};

    const status = windows.ntdll.NtWriteFile(
        file.handle,
        null,
        null,
        null,
        &status_block,
        &empty,
        0,
        null,
        null,
    );

    if (status != .SUCCESS) return error.WriteFailed;
}

fn pipe_write_close_unsupported(file: *const std.Io.File) error{WriteFailed}!void {
    comptime assert(builtin.target.os.tag != .windows);
    assert(file.handle >= 0);

    return error.WriteFailed;
}
