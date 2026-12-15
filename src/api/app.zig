const ApiApp = @import("../App.zig").ApiApp;
const Logger = @import("../Logger.zig");
const types = @import("types.zig");
const MachtooApp = types.MachtooApp;
const alignHandle = types.alignHandle;

pub fn create() ?*MachtooApp {
    const api_app_ptr = ApiApp.create() catch |err| {
        Logger.logAt(
            .err,
            .api,
            @src(),
            "machtoo_app_created failed: {s}",
            .{@errorName(err)},
        );
        return null;
    };
    const public_app_ptr: *MachtooApp = @ptrCast(api_app_ptr);
    return public_app_ptr;
}

pub fn destroy(handle: ?*MachtooApp) void {
    const public_ptr_handle = handle orelse return;
    const api_app_ptr = alignHandle(public_ptr_handle);
    api_app_ptr.destroy();
}
