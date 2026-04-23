//
//  WindowAccessor.swift
//  multiTask
//
//  Created by wangyong on 2026/4/23.
//

import SwiftUI

struct WindowAccessor: NSViewRepresentable {
    let onResolve: (NSWindow) -> Void

    final class Coordinator {
        weak var resolvedWindow: NSWindow?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()

        DispatchQueue.main.async {
            resolveIfNeeded(from: view, coordinator: context.coordinator)
        }

        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            resolveIfNeeded(from: nsView, coordinator: context.coordinator)
        }
    }

    private func resolveIfNeeded(from view: NSView, coordinator: Coordinator) {
        guard let window = view.window, coordinator.resolvedWindow !== window else { return }
        coordinator.resolvedWindow = window
        onResolve(window)
    }
}
