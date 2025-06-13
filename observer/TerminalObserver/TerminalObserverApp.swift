import SwiftUI
import AppKit

@main
struct TerminalObserverApp: App {
    @StateObject private var sessionManager = FileSessionManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(sessionManager)
                .onAppear {
                    // Set activation policy here when the app is fully initialized
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                    
                    sessionManager.startMonitoring()
                }
                .onDisappear {
                    sessionManager.stopMonitoring()
                }
        }
        .windowResizability(.contentSize)
    }
}
