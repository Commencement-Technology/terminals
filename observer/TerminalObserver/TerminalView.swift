import SwiftUI

struct TerminalView: View {
    let session: Session
    @State private var autoScroll = true
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(session.output.enumeratedLines()), id: \.offset) { index, line in
                        Text(line)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(colorForLine(line))
                            .textSelection(.enabled)
                            .id(index)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(NSColor.controlBackgroundColor))
            .onTapGesture {
                autoScroll = false
            }
            .onChange(of: session.output) {
                if autoScroll {
                    let lineCount = session.output.components(separatedBy: .newlines).count
                    proxy.scrollTo(lineCount - 1, anchor: .bottom)
                }
            }
        }
        .navigationTitle(session.id)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { autoScroll.toggle() }) {
                    Image(systemName: autoScroll ? "arrow.down.circle.fill" : "arrow.down.circle")
                }
                .help("Auto-scroll")
            }
        }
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

extension String {
    func enumeratedLines() -> [(offset: Int, element: String)] {
        return self.components(separatedBy: .newlines).enumerated().map { ($0.offset, $0.element) }
    }
}
