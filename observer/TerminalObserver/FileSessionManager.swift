import Foundation

struct Session: Identifiable, Hashable {
    let id: String
    let shell: String
    let cwd: String
    let status: String
    let created: Date
    var output: String
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct SessionMetadata: Codable {
    let id: String
    let shell: String
    let cwd: String
    let status: String
    let created: String
    let lastActivity: String
}

@MainActor
class FileSessionManager: ObservableObject {
    @Published var sessions: [Session] = []
    
    private let baseDir = "/tmp/mcp-terminals"
    private var timer: Timer?
    
    init() {
        createBaseDirIfNeeded()
    }
    
    func startMonitoring() {
        print("Starting to monitor: \(baseDir)")
        scanSessions()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            Task { @MainActor in
                self.scanSessions()
            }
        }
        print("Timer started for file monitoring")
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    func clearAllSessions() {
        do {
            // Remove all session directories
            let sessionDirs = try FileManager.default.contentsOfDirectory(atPath: baseDir)
            for sessionDir in sessionDirs {
                let sessionPath = "\(baseDir)/\(sessionDir)"
                try FileManager.default.removeItem(atPath: sessionPath)
                print("Removed session directory: \(sessionDir)")
            }
            
            // Clear the sessions array
            self.sessions = []
            print("Cleared all session files")
            
        } catch {
            print("Error clearing sessions: \(error)")
        }
    }
    
    func removeSession(_ sessionId: String) {
        do {
            let sessionPath = "\(baseDir)/\(sessionId)"
            try FileManager.default.removeItem(atPath: sessionPath)
            print("Removed session: \(sessionId)")
            
            // Remove from sessions array
            self.sessions.removeAll { $0.id == sessionId }
            
        } catch {
            print("Error removing session \(sessionId): \(error)")
        }
    }
    
    deinit {
        timer?.invalidate()
        timer = nil
    }
    
    private func createBaseDirIfNeeded() {
        try? FileManager.default.createDirectory(
            atPath: baseDir,
            withIntermediateDirectories: true,
            attributes: nil
        )
    }
    
    private func scanSessions() {
        do {
            let sessionDirs = try FileManager.default.contentsOfDirectory(atPath: baseDir)
            print("Found \(sessionDirs.count) session directories: \(sessionDirs)")
            
            var newSessions: [Session] = []
            
            for sessionDir in sessionDirs {
                if let session = loadSession(sessionId: sessionDir) {
                    print("Loaded session: \(session.id)")
                    newSessions.append(session)
                } else {
                    print("Failed to load session: \(sessionDir)")
                }
            }
            
            self.sessions = newSessions.sorted { $0.id < $1.id }
            print("Total sessions loaded: \(self.sessions.count)")
            
        } catch {
            print("Error scanning \(baseDir): \(error)")
        }
    }
    
    private func loadSession(sessionId: String) -> Session? {
        let metadataPath = "\(baseDir)/\(sessionId)/metadata.json"
        let outputPath = "\(baseDir)/\(sessionId)/output.log"
        
        guard let metadataData = try? Data(contentsOf: URL(fileURLWithPath: metadataPath)),
              let metadata = try? JSONDecoder().decode(SessionMetadata.self, from: metadataData) else {
            return nil
        }
        
        let output = (try? String(contentsOfFile: outputPath)) ?? ""
        let formatter = ISO8601DateFormatter()
        let created = formatter.date(from: metadata.created) ?? Date()
        
        return Session(
            id: metadata.id,
            shell: metadata.shell,
            cwd: metadata.cwd,
            status: metadata.status,
            created: created,
            output: output
        )
    }
}
