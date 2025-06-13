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
    private var lastSessionCount: Int = 0
    private var lastSessionIds: Set<String> = []
    
    init() {
        createBaseDirIfNeeded()
    }
    
    func startMonitoring() {
        print("Starting session monitoring at: \(baseDir)")
        scanSessions()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            Task { @MainActor in
                self.scanSessions()
            }
        }
        print("Session monitoring started (polling every 0.5s, only logging changes)")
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
            let currentSessionIds = Set(sessionDirs)
            
            // Only log when there are changes
            let hasChanges = sessionDirs.count != lastSessionCount || currentSessionIds != lastSessionIds
            
            if hasChanges {
                print("Sessions changed: Found \(sessionDirs.count) session directories: \(sessionDirs)")
            }
            
            var newSessions: [Session] = []
            var failedSessions: [String] = []
            
            for sessionDir in sessionDirs {
                if let session = loadSession(sessionId: sessionDir) {
                    newSessions.append(session)
                    
                    // Only log new sessions
                    if hasChanges && !lastSessionIds.contains(sessionDir) {
                        print("New session loaded: \(session.id)")
                    }
                } else {
                    failedSessions.append(sessionDir)
                }
            }
            
            // Log failed sessions and removed sessions
            if hasChanges {
                if !failedSessions.isEmpty {
                    print("Failed to load sessions: \(failedSessions)")
                }
                
                let removedSessions = lastSessionIds.subtracting(currentSessionIds)
                if !removedSessions.isEmpty {
                    print("Sessions removed: \(Array(removedSessions))")
                }
                
                print("Total sessions: \(newSessions.count)")
            }
            
            self.sessions = newSessions.sorted { $0.id < $1.id }
            self.lastSessionCount = sessionDirs.count
            self.lastSessionIds = currentSessionIds
            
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
