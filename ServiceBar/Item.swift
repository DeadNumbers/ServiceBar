//
//  Item.swift
//  ServiceBar
//
//  Created by user on 31.05.2026.
//

import Foundation

enum BrewError: LocalizedError {
    case brewNotFound
    case commandFailed(String)
    case emptyResponse
    
    var errorDescription: String? {
        switch self {
        case .brewNotFound:
            return "Homebrew is not installed or was not found at standard paths."
        case .commandFailed(let details):
            return "Command execution failed: \(details)"
        case .emptyResponse:
            return "Empty response received from Homebrew."
        }
    }
}

// Data model parsing the complete JSON output of: brew services info --all --json
struct BrewService: Codable, Identifiable {
    var id: String { name }
    let name: String
    let service_name: String?
    let running: Bool
    let loaded: Bool
    let schedulable: Bool?
    let pid: Int?
    let exit_code: Int?
    let user: String?
    let status: String
    let file: String?
    let registered: Bool?
    let loaded_file: String?
    let command: String?
    let working_dir: String?
    let root_dir: String?
    let log_path: String?
    let error_log_path: String?
}

final class BrewManager {
    static let shared = BrewManager()
    
    private init() {}
    
    // Direct lookup in standard Homebrew installation paths
    private func findBrewPath() -> String? {
        // Standard path on Apple Silicon Mac
        let appleSiliconPath = "/opt/homebrew/bin/brew"
       
        if FileManager.default.fileExists(atPath: appleSiliconPath) {
            return appleSiliconPath
        }
        
        // Standard path on Intel Mac
        let intelPath = "/usr/local/bin/brew"
        if FileManager.default.fileExists(atPath: intelPath) {
            return intelPath
        }
        
        return nil
    }
    
    // Executes a shell command
    private func runCommand(arguments: [String]) async -> Result<String, BrewError> {
        guard let brewPath = findBrewPath() else {
            return .failure(.brewNotFound)
        }
        
        let task = Process()
        task.executableURL = URL(fileURLWithPath: brewPath)
        task.arguments = arguments
        
        // Set up PATH and environment variables for brew to run correctly
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        task.environment = env
        
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        task.standardOutput = outputPipe
        task.standardError = errorPipe
        
        return await withCheckedContinuation { continuation in
            do {
                try task.run()
                task.waitUntilExit()
                
                let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                
                let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
                let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
                
                if let output = output, !output.isEmpty {
                    continuation.resume(returning: .success(output))
                } else if let error = error, !error.isEmpty {
                    continuation.resume(returning: .failure(.commandFailed(error)))
                } else {
                    continuation.resume(returning: .failure(.emptyResponse))
                }
            } catch {
                continuation.resume(returning: .failure(.commandFailed(error.localizedDescription)))
            }
        }
    }
    
    // Retrieves a list of all services
    func fetchServices() async -> Result<[BrewService], BrewError> {
        let result = await runCommand(arguments: ["services", "info", "--all", "--json"])
        
        switch result {
        case .success(let output):
            guard let data = output.data(using: .utf8) else {
                return .failure(.emptyResponse)
            }
            do {
                let services = try JSONDecoder().decode([BrewService].self, from: data)
                return .success(services)
            } catch {
                return .failure(.commandFailed("JSON decoding error: \(error.localizedDescription)"))
            }
        case .failure(let error):
            return .failure(error)
        }
    }
    
    // Manages a service (start, stop, restart)
    func controlService(action: String, name: String) async -> Bool {
        let result = await runCommand(arguments: ["services", action, name])
        switch result {
        case .success:
            return true
        case .failure:
            return false
        }
    }
}
