const std = @import("std");
const app = @import("api/app.zig");
const commands = @import("api/commands.zig");
const keys = @import("api/keys.zig");
const types = @import("api/types.zig");
const MachtooApp = types.MachtooApp;
const ApiCommand = types.ApiCommand;
const ApiKeyEvent = types.ApiKeyEvent;

pub const std_options: std.Options = .{
    .logFn = @import("Logger.zig").logFn,
    .log_level = .debug,
};

export fn machtoo_add(a: i32, b: i32) i32 {
    return a + b;
}

export fn machtoo_app_create() ?*MachtooApp {
    return app.create();
}

export fn machtoo_app_destroy(handle: ?*MachtooApp) void {
    app.destroy(handle);
}

export fn machtoo_app_read_commands(
    handle: ?*MachtooApp,
    out_commands: ?[*]ApiCommand,
    capacity: usize,
) usize {
    return commands.readCommands(handle, out_commands, capacity);
}

export fn machtoo_app_key_event(
    handle: ?*MachtooApp,
    event: ApiKeyEvent,
) bool {
    return keys.keyEvent(handle, event);
}
