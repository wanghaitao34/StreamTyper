//
//  StreamTyperApp.swift
//  StreamTyper
//
//  Created by Hector on 9/12/2025.
//  Copyright © 2025 Qingdao Yiben Zhengjing Education Co., Ltd. All rights reserved.
//

import SwiftUI
import ApplicationServices
import Combine

@main
struct StreamTyperApp: App {
    @State private var isTrusted = AXIsProcessTrusted()

    let permissionTimer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    init() {
        if AXIsProcessTrusted() {
            HotKeyManager.shared.start()
        }
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if isTrusted {
                    ContentView()
                } else {
                    PermissionOnboardingView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                configureWindow()
            }
            .onReceive(permissionTimer) { _ in
                refreshPermission()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                refreshPermission()
            }
        }
        .defaultSize(width: 540, height: 720)
        .commands {
            // Remove "New Window" menu item for single-window app
            CommandGroup(replacing: .newItem) { }
        }
    }
    
    private func refreshPermission() {
        let trusted = AXIsProcessTrusted()
        guard trusted != isTrusted else { return }
        isTrusted = trusted
        if trusted {
            HotKeyManager.shared.start()
        } else {
            HotKeyManager.shared.stop()
        }
    }

    private func configureWindow() {
        DispatchQueue.main.async {
            for window in NSApplication.shared.windows {
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
                // Let macOS handle the window background color based on system appearance
                window.backgroundColor = .windowBackgroundColor
                window.isOpaque = true
            }
        }
    }
}
