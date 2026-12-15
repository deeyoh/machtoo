//
//  SwiftActionHandler.swift
//  machtoo
//
//  Created by Ryan Dioneda on 12/15/26.
//

import AppKit
import MachtooKit

@MainActor
final class SwiftActionHandler {
    private weak var panel: NSPanel?
    private let focusListAction: @MainActor () -> Void

    // Supply a focus action once CommandsView exposes list focus control.
    init(
        panel: NSPanel,
        focusList: @escaping @MainActor () -> Void = {}
    ) {
        self.panel = panel
        self.focusListAction = focusList
    }

    func hideMainWindow() {
        self.panel?.orderOut(nil)
    }

    func focusList() {
        focusListAction()
    }

    /// The owner must retain this handler until unregistering it, and must
    /// unregister before destroying the app handle. Zig must invoke these
    /// callbacks on the main thread, as it does for local key events.
    @discardableResult
    func register(appHandle: OpaquePointer) -> Bool {
        let callbacks = MachtooActionCallbacks(
            handler_ptr: UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque()),
            hide_main_window: { context in
                guard let context else { return }

                MainActor.assumeIsolated {
                    let handler = Unmanaged<SwiftActionHandler>
                        .fromOpaque(context)
                        .takeUnretainedValue()
                    handler.hideMainWindow()
                }
            },
            focus_list: { context in
                guard let context else { return }

                MainActor.assumeIsolated {
                    let handler = Unmanaged<SwiftActionHandler>
                        .fromOpaque(context)
                        .takeUnretainedValue()
                    handler.focusList()
                }
            }
        )

        return machtoo_app_set_action_callbacks(appHandle, callbacks)
    }

    /// Clears the app's callbacks. Call only while this handler owns the
    /// registration, before releasing it or destroying the app handle.
    func unregister(appHandle: OpaquePointer) {
        machtoo_app_clear_action_callbacks(appHandle)
    }
}
