const ApiApp = @import("../App.zig").ApiApp;

pub const ApiString = extern struct {
    ptr: ?[*]const u8,
    len: usize,
};

pub const ApiCommand = extern struct {
    id: ApiString,
    name: ApiString,
    description: ApiString,
};

pub const ApiKeyEvent = extern struct {
    action: c_int,
    native_keycode: u32,
    mods: u32,
};

pub const ApiActionCallbacks = extern struct {
    handler_ptr: *const anyopaque,
    hide_main_window: *const fn (ptr: *const anyopaque) callconv(.c) void,
    focus_list: *const fn (ptr: *const anyopaque) callconv(.c) void,
};

/// Public handle type that matches the MachtooApp struct
/// in the header file. The internal fields are intentionally
/// unavailable.
pub const MachtooApp = opaque {};

/// Restores proper alignment from the opaque public app pointer
/// to the Zig internal `ApiApp` pointer.
pub fn alignHandle(handle: *MachtooApp) *ApiApp {
    return @ptrCast(@alignCast(handle));
}
