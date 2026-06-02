//
//  ContentView.swift
//  ServiceBar
//
//  Created by user on 31.05.2026.
//

import ServiceManagement
import SwiftUI

struct ContentView: View {
    @State private var services: [BrewService] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isBrewMissing = false
    @State private var expandedServiceId: String?
    @State private var isAutostartEnabled = false

    // Used for clipboard copy animation
    @State private var copiedPathId: String?

    // Computed statistic for the header badge
    private var runningCount: Int {
        services.filter { $0.running }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            // Native Widget Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ServiceBar")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                    Text("Homebrew Services")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Native-looking "active services" pill badge
                if !isBrewMissing && errorMessage == nil && !services.isEmpty {
                    Text("\(runningCount) Active")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundColor(.green)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.green.opacity(0.2), lineWidth: 1)
                        )
                        .padding(.trailing, 8)
                }

                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.7)
                } else {
                    Button(action: {
                        Swift.Task {
                            await loadServices()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Refresh list (Cmd+R)")
                    .keyboardShortcut("r", modifiers: .command)
                    .disabled(isBrewMissing)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)  // Gives that native blur effect

            Divider()
                .opacity(0.4)

            // Main Widget Scroll Area
            if isBrewMissing {
                // Error Widget Screen
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.orange.opacity(0.12))
                            .frame(width: 52, height: 52)
                        Image(systemName: "shippingbox.and.arrow.backward")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(.orange)
                    }

                    Text("Homebrew Missing")
                        .font(.system(size: 13, weight: .bold, design: .rounded))

                    Text(
                        "The brew executable was not found. Please install Homebrew to start managing your local services."
                    )
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .lineSpacing(2)

                    VStack(spacing: 6) {
                        Link(destination: URL(string: "https://brew.sh")!) {
                            HStack {
                                Text("Get Homebrew")
                                    .font(.system(size: 11, weight: .semibold))
                                Image(systemName: "arrow.up.forward")
                                    .font(.system(size: 8, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.blue)

                        Button("Verify Installation") {
                            Swift.Task {
                                await loadServices()
                            }
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                        .font(.system(size: 11))
                    }
                    .padding(.horizontal, 32)
                }
                .padding(.vertical, 24)
                .frame(maxHeight: .infinity)
            } else if let errorMessage = errorMessage {
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.red.opacity(0.1))
                            .frame(width: 52, height: 52)
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 20))
                            .foregroundColor(.red)
                    }

                    Text("Execution Error")
                        .font(.system(size: 13, weight: .bold, design: .rounded))

                    Text(errorMessage)
                        .font(.system(size: 10, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 16)

                    Button("Retry Connection") {
                        Swift.Task {
                            await loadServices()
                        }
                    }
                    .buttonStyle(.bordered)
                    .font(.system(size: 11))
                }
                .padding(.vertical, 24)
                .frame(maxHeight: .infinity)
            } else if services.isEmpty && !isLoading {
                VStack(spacing: 10) {
                    Image(systemName: "tray.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No Services Configured")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxHeight: .infinity)
                .frame(height: 180)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(services) { service in
                            serviceRow(for: service)
                        }
                    }
                    .padding(12)
                }
                .frame(maxHeight: 800)  // Increased height for better list view comfort
            }

            Divider()
                .opacity(0.4)

            // Native Bottom Control Panel
            HStack(spacing: 12) {
                // Elegant Native Toggle
                Toggle(isOn: $isAutostartEnabled) {
                    HStack(spacing: 4) {
                        Image(systemName: "command")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text("Launch at Login")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                    }
                }
                .toggleStyle(.checkbox)
                .onChange(of: isAutostartEnabled) { _, newValue in
                    toggleAutostart(newValue)
                }

                Spacer()

                // Small native styled Close/Quit Button
                Button(action: {
                    withAnimation {
                        NSApplication.shared.terminate(nil)
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "power")
                            .font(.system(size: 9, weight: .bold))
                        Text("Quit")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .font(.system(size: 10))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
        }
        .frame(width: 360)  // Increased width to give configuration paths/buttons more room
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
        .onAppear {
            checkAutostartStatus()
            Swift.Task {
                await loadServices()
            }
        }
    }

    // Service Widget Card
    @ViewBuilder
    private func serviceRow(for service: BrewService) -> some View {
        let isExpanded = expandedServiceId == service.id
        let isError = service.status == "error"

        VStack(spacing: 0) {
            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                    if isExpanded {
                        expandedServiceId = nil
                    } else {
                        expandedServiceId = service.id
                    }
                }
            }) {
                HStack(spacing: 12) {
                    // Status Pill (Like Apple Weather / System Widgets)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(
                                service.running
                                    ? Color.green
                                    : (isError ? Color.red : Color.secondary.opacity(0.8))
                            )
                            .frame(width: 6, height: 6)

                        Text(service.running ? "ACTIVE" : (isError ? "ERROR" : "OFF"))
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .foregroundColor(
                                service.running ? .green : (isError ? .red : .secondary))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(
                                service.running
                                    ? Color.green.opacity(0.08)
                                    : (isError
                                        ? Color.red.opacity(0.08) : Color.primary.opacity(0.03)))
                    )
                    .overlay(
                        Capsule()
                            .stroke(
                                service.running
                                    ? Color.green.opacity(0.15)
                                    : (isError
                                        ? Color.red.opacity(0.15) : Color.primary.opacity(0.06)),
                                lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 1) {
                        Text(service.name)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        if service.running, let user = service.user {
                            Text("\(user) • PID: \(service.pid ?? 0)")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.secondary)
                        } else if isError {
                            Text("Exit Code: \(service.exit_code ?? -1)")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.red.opacity(0.8))
                        } else {
                            Text("Service inactive")
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.secondary.opacity(0.5))
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Expanded System Console/Options Area
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                        .opacity(0.3)
                        .padding(.vertical, 2)

                    // Display Executable Command (Console block style)
                    if let command = service.command {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("LAUNCH COMMAND")
                                .font(.system(size: 8, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                            Text(command)
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundColor(.primary.opacity(0.8))
                                .padding(5)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.primary.opacity(0.03))
                                .cornerRadius(4)
                        }
                    }

                    // Config File Row
                    if let file = service.file {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("CONFIGURATION PATH")
                                    .font(.system(size: 8, weight: .bold, design: .rounded))
                                    .foregroundColor(.secondary)
                                Text(file)
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundColor(.primary.opacity(0.7))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            Button(action: {
                                copyToClipboard(text: file, id: service.id + "-file")
                            }) {
                                Image(
                                    systemName: copiedPathId == (service.id + "-file")
                                        ? "checkmark.circle.fill" : "doc.on.doc"
                                )
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(
                                    copiedPathId == (service.id + "-file") ? .green : .secondary
                                )
                                .padding(5)
                                .background(Color.primary.opacity(0.03))
                                .cornerRadius(5)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Log Files Row with quick open actions
                    if let logPath = service.log_path, !logPath.isEmpty {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("LOGS PATH")
                                    .font(.system(size: 8, weight: .bold, design: .rounded))
                                    .foregroundColor(.secondary)
                                Text(logPath)
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundColor(.primary.opacity(0.7))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer()

                            HStack(spacing: 4) {
                                Button(action: {
                                    openFileInConsole(path: logPath)
                                }) {
                                    Image(systemName: "eyeglasses")
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundColor(.secondary)
                                        .padding(5)
                                        .background(Color.primary.opacity(0.03))
                                        .cornerRadius(5)
                                }
                                .buttonStyle(.plain)
                                .help("View live logs")

                                Button(action: {
                                    copyToClipboard(text: logPath, id: service.id + "-log")
                                }) {
                                    Image(
                                        systemName: copiedPathId == (service.id + "-log")
                                            ? "checkmark.circle.fill" : "doc.on.doc"
                                    )
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundColor(
                                        copiedPathId == (service.id + "-log") ? .green : .secondary
                                    )
                                    .padding(5)
                                    .background(Color.primary.opacity(0.03))
                                    .cornerRadius(5)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Native style Action Capsule Buttons
                    HStack(spacing: 6) {
                        if service.running {
                            Button(action: {
                                Swift.Task {
                                    await control(action: "stop", name: service.name)
                                }
                            }) {
                                HStack {
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("Stop")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)

                            Button(action: {
                                Swift.Task {
                                    await control(action: "restart", name: service.name)
                                }
                            }) {
                                HStack {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("Restart")
                                        .font(.system(size: 10, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                            }
                            .buttonStyle(.bordered)
                        } else {
                            Button(action: {
                                Swift.Task {
                                    await control(action: "start", name: service.name)
                                }
                            }) {
                                HStack {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("Start Service")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(isError ? .orange : .green)
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
                .transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .top)).animation(
                            .easeOut(duration: 0.12)),
                        removal: .opacity.animation(.easeIn(duration: 0.08))
                    ))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(NSColor.windowBackgroundColor).opacity(isExpanded ? 0.4 : 0.15))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.primary.opacity(isExpanded ? 0.1 : 0.04), lineWidth: 1)
        )
    }

    // Load services list
    private func loadServices() async {
        isLoading = true
        errorMessage = nil
        isBrewMissing = false

        let result = await BrewManager.shared.fetchServices()
        switch result {
        case .success(let fetchedServices):
            withAnimation {
                self.services = fetchedServices
            }
        case .failure(let error):
            if case .brewNotFound = error {
                self.isBrewMissing = true
            } else {
                self.errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }

    // Service power control actions
    private func control(action: String, name: String) async {
        isLoading = true
        let success = await BrewManager.shared.controlService(action: action, name: name)
        if success {
            await loadServices()
        } else {
            errorMessage = "Failed to \(action) \(name)"
            isLoading = false
        }
    }

    // Clipboard copying with visual feedback
    private func copyToClipboard(text: String, id: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        withAnimation(.spring()) {
            copiedPathId = id
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if copiedPathId == id {
                withAnimation {
                    copiedPathId = nil
                }
            }
        }
    }

    // Opens a log file in the system default viewer
    private func openFileInConsole(path: String) {
        let fileURL = URL(fileURLWithPath: path)
        if FileManager.default.fileExists(atPath: path) {
            NSWorkspace.shared.open(fileURL)
        } else {
            let parentDir = fileURL.deletingLastPathComponent()
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: parentDir.path)
        }
    }

    // Check if app is set to launch at login
    private func checkAutostartStatus() {
        if #available(macOS 13.0, *) {
            isAutostartEnabled = SMAppService.mainApp.status == .enabled
        }
    }

    // Register or unregister launch-at-login settings
    private func toggleAutostart(_ enable: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enable {
                    if SMAppService.mainApp.status != .enabled {
                        try SMAppService.mainApp.register()
                    }
                } else {
                    if SMAppService.mainApp.status == .enabled {
                        try SMAppService.mainApp.unregister()
                    }
                }
            } catch {
                print("Error changing autostart settings: \(error)")
            }
        }
    }
}

// Visual effect view wrapper for blurred backgrounds on macOS
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let visualEffectView = NSVisualEffectView()
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
        visualEffectView.state = .active
        return visualEffectView
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

#Preview {
    ContentView()
}
