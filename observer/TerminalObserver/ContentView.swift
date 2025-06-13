import SwiftUI

struct ContentView: View {
    @EnvironmentObject var sessionManager: FileSessionManager
    @State private var showingClearConfirmation = false
    @State private var viewMode: ViewMode = .grid
    @State private var selectedSession: Session?
    
    enum ViewMode {
        case sidebar, grid
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // View mode toggle
            HStack {
                Picker("View Mode", selection: $viewMode) {
                    Text("Sidebar").tag(ViewMode.sidebar)
                    Text("Grid").tag(ViewMode.grid)
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(maxWidth: 200)
                
                Spacer()
                
                // Toolbar buttons
                Menu {
                    Button("Clear All Sessions (c)", role: .destructive) {
                        showingClearConfirmation = true
                    }
                    
                    if viewMode == .sidebar, let selected = selectedSession {
                        Button("Remove '\(selected.id)' (d)", role: .destructive) {
                            sessionManager.removeSession(selected.id)
                        }
                    }
                    
                    Divider()
                    
                    Button("Refresh (r)") {
                        sessionManager.stopMonitoring()
                        sessionManager.startMonitoring()
                    }
                    
                    Button("Toggle View (g)") {
                        viewMode = viewMode == .grid ? .sidebar : .grid
                    }
                    
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title2)
                }
                .menuStyle(BorderlessButtonMenuStyle())
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Content based on view mode
            if viewMode == .sidebar {
                sidebarView
            } else {
                gridView
            }
        }
        .onKeyPress { keyPress in
            switch keyPress.characters {
            case "c":
                showingClearConfirmation = true
                return .handled
            case "r":
                sessionManager.stopMonitoring()
                sessionManager.startMonitoring()
                return .handled
            case "g":
                viewMode = viewMode == .grid ? .sidebar : .grid
                return .handled
            case "d":
                if viewMode == .sidebar, let selected = selectedSession {
                    sessionManager.removeSession(selected.id)
                    return .handled
                }
            default:
                break
            }
            return .ignored
        }
        .confirmationDialog(
            "Clear All Sessions?",
            isPresented: $showingClearConfirmation,
            titleVisibility: .visible
        ) {
            Button("Clear All", role: .destructive) {
                sessionManager.clearAllSessions()
                selectedSession = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove all session files from /tmp/mcp-terminals/. Active MCP sessions will recreate their files automatically.")
        }
    }
    
    // Original sidebar view
    private var sidebarView: some View {
        NavigationSplitView {
            List(sessionManager.sessions, id: \.id, selection: $selectedSession) { session in
                SessionRowView(session: session)
                    .tag(session)
            }
            .navigationTitle("Sessions")
        } detail: {
            if let session = selectedSession {
                TerminalView(session: session)
            } else if sessionManager.sessions.isEmpty {
                helpView
            } else {
                Text("Select a session from the sidebar")
                    .foregroundColor(.secondary)
            }
        }
        .onChange(of: sessionManager.sessions) {
            updateSelectedSession()
        }
    }
    
    // New grid view showing all sessions
    private var gridView: some View {
        VStack {
            if sessionManager.sessions.isEmpty {
                helpView
            } else {
                // Title
                HStack {
                    Text("Terminal Grid (\(sessionManager.sessions.count) sessions)")
                        .font(.title2)
                        .fontWeight(.medium)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Grid content
                ScrollView {
                    LazyVGrid(columns: gridColumns, spacing: 12) {
                        ForEach(sessionManager.sessions, id: \.id) { session in
                            GridTerminalView(session: session, sessionManager: sessionManager)
                        }
                    }
                    .padding()
                }
            }
        }
    }
    
    private var gridColumns: [GridItem] {
        let sessionCount = sessionManager.sessions.count
        
        if sessionCount == 1 {
            return [GridItem(.flexible())]
        } else if sessionCount <= 4 {
            return Array(repeating: GridItem(.flexible()), count: min(2, sessionCount))
        } else {
            return Array(repeating: GridItem(.flexible()), count: 3)
        }
    }
    
    private var helpView: some View {
        VStack(spacing: 12) {
            Text("No sessions found")
                .foregroundColor(.secondary)
                .font(.title2)
            
            Text("Keyboard shortcuts:")
                .font(.headline)
                .padding(.top)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("c - Clear all sessions")
                Text("r - Refresh sessions")
                Text("g - Toggle grid/sidebar view")
                if viewMode == .sidebar {
                    Text("d - Delete selected session")
                }
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func updateSelectedSession() {
        if selectedSession == nil && !sessionManager.sessions.isEmpty {
            selectedSession = sessionManager.sessions.first
        }
        if let current = selectedSession,
           !sessionManager.sessions.contains(where: { $0.id == current.id }) {
            selectedSession = sessionManager.sessions.first
        }
        if let current = selectedSession,
           let updated = sessionManager.sessions.first(where: { $0.id == current.id }) {
            selectedSession = updated
        }
    }
}

struct GridTerminalView: View {
    let session: Session
    let sessionManager: FileSessionManager
    @State private var autoScroll = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Session header
            HStack {
                Circle()
                    .fill(session.status == "running" ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                
                Text(session.id)
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.medium)
                
                Spacer()
                
                Button(action: { autoScroll.toggle() }) {
                    Image(systemName: autoScroll ? "arrow.down.circle.fill" : "arrow.down.circle")
                        .font(.caption)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: { sessionManager.removeSession(session.id) }) {
                    Image(systemName: "xmark.circle")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Terminal content
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 1) {
                        ForEach(Array(session.output.enumeratedLines()), id: \.offset) { index, line in
                            Text(line)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(colorForLine(line))
                                .textSelection(.enabled)
                                .id(index)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(6)
                }
                .background(Color(NSColor.textBackgroundColor))
                .onChange(of: session.output) {
                    if autoScroll {
                        let lineCount = session.output.components(separatedBy: .newlines).count
                        withAnimation(.easeOut(duration: 0.1)) {
                            proxy.scrollTo(lineCount - 1, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .frame(minHeight: 250)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(NSColor.separatorColor), lineWidth: 1)
        )
    }
    
    private func colorForLine(_ line: String) -> Color {
        if line.hasPrefix("[STDERR]") {
            return .red
        } else if line.hasPrefix("$ ") {
            return .blue
        } else if line.contains("%") && line.trimmingCharacters(in: .whitespacesAndNewlines) == "%" {
            return .secondary
        } else {
            return .primary
        }
    }
}

struct SessionRowView: View {
    let session: Session
    
    var body: some View {
        HStack {
            Circle()
                .fill(session.status == "running" ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(session.id)
                    .font(.system(.body, design: .monospaced))
                Text(session.shell)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 2)
    }
}
