const types = @import("types.zig");

const MachtooApp = types.MachtooApp;
const ApiActionCallbacks = types.ApiActionCallbacks;

pub fn setActionCallbacks(
    handle: ?*MachtooApp,
    callbacks: ApiActionCallbacks,
) bool {
    const public_handle = handle orelse return false;
    const api_app_ptr = types.alignHandle(public_handle);

    api_app_ptr.*.app.state.action_handler = .{
        .ptr = callbacks.handler_ptr,
        .hideMainWindowFn = callbacks.hide_main_window,
        .focusListFn = callbacks.focus_list,
    };
    return true;
}

pub fn clearActionCallbacks(
    handle: ?*MachtooApp,
) void {
    const public_handle = handle orelse return;
    const api_app_ptr = types.alignHandle(public_handle);

    api_app_ptr.*.app.state.action_handler = null;
}
