//
//  ServiceBarApp.swift
//  ServiceBar
//
//  Created by user on 31.05.2026.
//

import SwiftUI

@main
struct ServiceBarApp: App {
    var body: some Scene {
        // Using MenuBarExtra instead of standard WindowGroup for a status bar application
        MenuBarExtra("ServiceBar", systemImage: "waveform.path.ecg.text") {
            ContentView()
        }
        .menuBarExtraStyle(.window) // Renders as an interactive window/popover
    }
}
