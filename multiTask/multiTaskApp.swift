//
//  multiTaskApp.swift
//  multiTask
//
//  Created by wangyong on 2026/4/23.
//

import SwiftUI

@main
struct multiTaskApp: App {
    @StateObject private var controller = TopDropController()
    @StateObject private var store = TaskBoardStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(controller)
                .environmentObject(store)
        }
        .defaultSize(width: controller.panelWidth, height: controller.expandedHeight)
    }
}
