//
//  TopDropController.swift
//  multiTask
//
//  Created by wangyong on 2026/4/23.
//

import AppKit
import Combine
import QuartzCore
import SwiftUI

@MainActor
final class TopDropController: ObservableObject {
    @Published private(set) var isExpanded = false

    let panelWidth: CGFloat = 1180
    let collapsedHeight: CGFloat = 1
    let expandedHeight: CGFloat = 560
    let collapsedWidth: CGFloat = 1

    private let topInset: CGFloat = 8
    private let rightInset: CGFloat = 12
    private let hotZoneSize: CGFloat = 4
    private let collapseDelay: TimeInterval = 0.28

    private weak var window: NSWindow?
    private var activeScreen: NSScreen?
    private var monitorTimer: Timer?
    private var collapseWorkItem: DispatchWorkItem?

    deinit {
        monitorTimer?.invalidate()
    }

    var currentHeight: CGFloat {
        isExpanded ? expandedHeight : collapsedHeight
    }

    func attach(window: NSWindow) {
        guard self.window !== window else { return }

        self.window = window
        configure(window: window)
        updateWindowFrame(expanded: isExpanded, animated: false, preferredScreen: NSScreen.main)
        startMonitoringIfNeeded()
        window.orderFrontRegardless()
    }

    func expandManually() {
        expand(on: activeScreen ?? NSScreen.main, animated: false)
    }

    func collapseManually() {
        collapse(animated: false, preferredScreen: activeScreen ?? NSScreen.main)
    }

    private func configure(window: NSWindow) {
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isMovable = false
        window.isMovableByWindowBackground = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.styleMask = [.borderless, .fullSizeContentView]
        window.ignoresMouseEvents = false
        window.acceptsMouseMovedEvents = true
    }

    private func startMonitoringIfNeeded() {
        guard monitorTimer == nil else { return }

        let timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self else { return }
            MainActor.assumeIsolated {
                self.evaluateMousePosition()
            }
        }

        RunLoop.main.add(timer, forMode: .common)
        monitorTimer = timer
    }

    private func evaluateMousePosition() {
        let mouseLocation = NSEvent.mouseLocation
        let mouseScreen = screen(containing: mouseLocation) ?? activeScreen ?? NSScreen.main

        if let mouseScreen {
            activeScreen = mouseScreen
        }

        let isInHotZone = mouseScreen.map { screen in
            mouseLocation.x >= (screen.frame.maxX - hotZoneSize) &&
            mouseLocation.y >= (screen.frame.maxY - hotZoneSize)
        } ?? false
        let isInPanel = window?.frame.insetBy(dx: -10, dy: -12).contains(mouseLocation) ?? false

        if isInHotZone || isInPanel {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            if !isExpanded {
                expand(on: mouseScreen, animated: false)
            } else {
                updateWindowFrame(expanded: true, animated: false, preferredScreen: mouseScreen)
            }
        } else {
            scheduleCollapse(preferredScreen: mouseScreen)
        }
    }

    private func expand(on screen: NSScreen?, animated: Bool) {
        guard !isExpanded else {
            updateWindowFrame(expanded: true, animated: animated, preferredScreen: screen)
            return
        }

        isExpanded = true
        updateWindowFrame(expanded: true, animated: animated, preferredScreen: screen)
        window?.orderFrontRegardless()
    }

    private func collapse(animated: Bool, preferredScreen: NSScreen?) {
        collapseWorkItem?.cancel()
        collapseWorkItem = nil

        guard isExpanded else { return }

        isExpanded = false
        updateWindowFrame(expanded: false, animated: animated, preferredScreen: preferredScreen)
    }

    private func scheduleCollapse(preferredScreen: NSScreen?) {
        guard collapseWorkItem == nil else { return }

        let workItem = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.collapseWorkItem = nil

                let mouseLocation = NSEvent.mouseLocation
                let screen = self.screen(containing: mouseLocation) ?? preferredScreen
                let stillInHotZone = screen.map { targetScreen in
                    mouseLocation.x >= (targetScreen.frame.maxX - self.hotZoneSize) &&
                    mouseLocation.y >= (targetScreen.frame.maxY - self.hotZoneSize)
                } ?? false
                let stillInPanel = self.window?.frame.insetBy(dx: -10, dy: -12).contains(mouseLocation) ?? false

                if !stillInHotZone && !stillInPanel {
                    self.collapse(animated: false, preferredScreen: screen)
                }
            }
        }

        collapseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + collapseDelay, execute: workItem)
    }

    private func updateWindowFrame(expanded: Bool, animated: Bool, preferredScreen: NSScreen?) {
        guard let window else { return }

        let targetScreen = preferredScreen ?? activeScreen ?? NSScreen.main
        guard let targetScreen else { return }

        activeScreen = targetScreen

        let nextHeight = expanded ? expandedHeight : collapsedHeight
        let nextWidth = expanded ? panelWidth : collapsedWidth
        let frame = NSRect(
            x: targetScreen.frame.maxX - nextWidth - rightInset,
            y: targetScreen.frame.maxY - nextHeight - topInset,
            width: nextWidth,
            height: nextHeight
        )

        guard !window.frame.equalTo(frame) else { return }

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.22
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window.animator().setFrame(frame, display: true)
            }
        } else {
            window.setFrame(frame, display: true)
        }
    }

    private func screen(containing point: NSPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
    }
}
