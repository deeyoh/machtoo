const std = @import("std");
const Io = std.Io;
const App = @import("App.zig");
const Logger = @import("Logger.zig");
const inputpkg = @import("inputpkg.zig");
const gtk = @import("gtk");
const gio = @import("gio");
const gdk = @import("gdk");
const GTKActionHandler = @import("gtkui/uipkg.zig").GTKActionHandler;
const file_load = @import("inputpkg.zig").file_load;

//ui specific
const uipkg = @import("gtkui/uipkg.zig");

pub const std_options: std.Options = .{
    .logFn = @import("Logger.zig").logFn,
    .log_level = .debug,
};

const MachtooGTKCtx = struct {
    app: ?*App = null,
    alloc: std.mem.Allocator,
    io: std.Io,
    environ_map: *std.process.Environ.Map,

    window: ?*gtk.ApplicationWindow = null,
    commands_vm: ?uipkg.CommandsView.Model = null,
    // Initialized in activate before registration in app; lives throughout GTK's run loop.
    action_handler: GTKActionHandler = undefined,
};

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;
    const io = init.io;
    const environ_map = init.environ_map;

    const gtk_app = gtk.Application.new("com.deeyoh.machtoo", .{});
    defer gtk_app.unref();

    var context: MachtooGTKCtx = .{
        .alloc = alloc,
        .io = io,
        .environ_map = environ_map
    };

    defer { if (context.app) |app| app.destroy(); }

    _ = gio.Application.signals.startup.connect(
        gtk_app,
        *MachtooGTKCtx,
        startup,
        &context,
        .{},
    );

    _ = gio.Application.signals.activate.connect(
        gtk_app,
        *MachtooGTKCtx,
        activate,
        &context,
        .{},
    );

    _ = gtk_app.as(gio.Application).run(0, null);
}

/// Initializes the core app logic only on a primary instance. On non-primary
/// instances, this callback does not run.
fn startup(app: *gtk.Application, context: *MachtooGTKCtx) callconv(.c) void {
    const app_ptr = App.create(
        context.alloc,
        context.io,
        context.environ_map
    ) catch |err| {
        Logger.logAt(.err, .app, @src(), "failed to create app: {}", .{ err });
        app.as(gio.Application).quit();
        return;
    };

    context.app = app_ptr;
    context.commands_vm = .{
        .storage = &app_ptr.state.commands,
    };

    //
    // initStylesProvider
    initStylesProvider() catch |err| {
        Logger.logAt(
            .debug,
            .app,
            @src(),
            "failed to set up GTK styles: {}",
            .{err},
        );
        return;
    };
}

fn activate(app: *gtk.Application, context: *MachtooGTKCtx) callconv(.c) void {
    if (context.window) |window| {
        window.as(gtk.Window).present();
        Logger.logAt(
            .info,
            .app,
            @src(),
            "existing window found",
            .{}
        );
        return;
    }

    const gtk_window_ptr = gtk.ApplicationWindow.new(app);
    context.*.window = gtk_window_ptr;
    const window = gtk_window_ptr.as(gtk.Window);

    const keys = gtk.EventControllerKey.new();

    const app_ctx = context.app orelse {
        Logger.logAt(.err, .app, @src(), "missing app data in GTK primary application", .{});
        return;
    };

    _ = gtk.EventControllerKey.signals.key_pressed.connect(
        keys,
        *App,
        onKeyPressed,
        app_ctx,
        .{},
    );

    keys.as(gtk.EventController).setPropagationPhase(.capture);
    window.as(gtk.Widget).addController(keys.as(gtk.EventController));

    window.setTitle("Machtoo");
    window.setDefaultSize(800, 600);

    const commands_vm_ptr = if (context.commands_vm) |*vm| vm else return;

    const commands_view = uipkg.CommandsView.create(
        app_ctx.allocator,
        commands_vm_ptr,
    ) catch |err| {
        Logger.logAt(
            .err,
            .app,
            @src(),
            "failed to create commands view: {}",
            .{err},
        );
        return;
    };


    const main_view_content = gtk.Box.new(.vertical, 8);
    const search_bar = gtk.SearchEntry.new();

    main_view_content.append(search_bar.as(gtk.Widget));
    main_view_content.append(commands_view.widget());

    context.action_handler = GTKActionHandler.init(
        window,
        commands_view,
    );
    context.action_handler.register(app_ctx);

    window.setChild(main_view_content.as(gtk.Widget));
    window.present();
    _ = search_bar.as(gtk.Widget).grabFocus();
}

fn onKeyPressed(
    _: *gtk.EventControllerKey,
    keyval: c_uint,
    keycode: c_uint,
    state: gdk.ModifierType,
    app: *App,
) callconv(.c) c_int {
    _ = keyval;
    // Logger.logAt(
    //     .info,
    //     .app,
    //     @src(),
    //     // "keyval={d} | keycode={d} | mods={any}",
    //     "Pressed: {d}",
    //     // .{ keyval, keycode, state }
    //     .{ keycode }
    // );

    const physical_key = inputpkg.keycodes.translate(keycode);

    Logger.logAt(
        .info,
        .app,
        @src(),
        "Pressed: {}",
        .{ physical_key }
    );

    var mods: inputpkg.key.Mods = .{};

    //@TODO: ADD THE REMAINING MODIFIERS
    if (state.super_mask) mods.bits |= inputpkg.key.Mods.super;
    if (state.control_mask) mods.bits |= inputpkg.key.Mods.control;

    const event: inputpkg.KeyEvent = .{
        .action = .press,
        .physical_key = physical_key,
        .mods = mods
    };

    const handled = app.*.handleKeyEvent(event);
    return @intFromBool(handled);
}

/// INITS STYLES
fn initStylesProvider(
    // alloc: std.mem.Allocator,
    // environ_map: *std.process.Environ.Map,
    // io: std.Io,
) !void {
    // NO NEED TO CREATE DEFAULT... the file is embedded, so do not create file.
    // const styles_path = try file_load.configFilePath(
    //     alloc,
    //     environ_map,
    //     "styles.css",
    // );
    // defer alloc.free(styles_path);

    // _ = std.Io.Dir.cwd().openFile(io, styles_path, .{}) catch |err| switch (err) {
    //     error.FileNotFound => {
    //         Logger.logAt(
    //             .debug,
    //             .app,
    //             @src(),
    //             "styles not found; creating default: {s}",
    //             .{styles_path},
    //         );
    //         const cwd = std.Io.Dir.cwd();
    //
    //         if (std.Io.Dir.path.dirname(styles_path)) |parent| {
    //             try cwd.createDirPath(io, parent);
    //         }
    //
    //         const created = try cwd.createFile(io, styles_path, .{
    //             .read = true,
    //             .exclusive = true
    //         });
    //         errdefer created.close(io);
    //
    //         var buffer: [4096]u8 = undefined;
    //         var writer = created.writerStreaming(io, &buffer);
    //
    //         try writer.interface.writeAll(inputpkg.gtk_styles);
    //         try writer.interface.flush();
    //     },
    //     else => return err,
    // };

    const defaults_provider = gtk.CssProvider.new();
    defer defaults_provider.unref();
    
    defaults_provider.loadFromString(inputpkg.gtk_styles);

    const display = gdk.Display.getDefault() 
        orelse return error.MissingGdkDisplay;

    gtk.StyleContext.addProviderForDisplay(
        display,
        defaults_provider.as(gtk.StyleProvider),
        gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
    );

    //load user optionals
}
