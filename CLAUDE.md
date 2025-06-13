# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Model Context Protocol (MCP) Server that provides persistent terminal session management. It allows AI tools to create, manage, and interact with persistent shell sessions through 8 MCP tools.

## Development Commands

```bash
# Build the project
npm run build

# Watch mode for development
npm run dev

# Run the built server
npm start
```

## Architecture

### Core Components

- **`src/index.ts`**: MCP server entry point that defines 8 terminal management tools
- **`src/session-manager.ts`**: Core session management with `TerminalSession` and `SessionManager` classes

### Key Patterns

- **Session Persistence**: Each session creates a directory in `/tmp/mcp-terminals/{sessionId}/` with metadata and output logs
- **Buffer Management**: Circular buffers maintain last 1000 lines of stdout/stderr per session
- **Default Session**: Single-session workflows can use a default session for convenience
- **Non-Interactive Shells**: All sessions spawn without `-i` flag for pipe-based communication compatibility
- **Memory Management**: Proper event listener cleanup prevents memory leaks during command execution
- **Error Handling**: Comprehensive error handling for file operations and process management

### MCP Tools Provided

1. `create_session` - Create new persistent sessions
2. `list_sessions` - List active sessions  
3. `execute_in_session` - Run commands in specific sessions
4. `get_session_output` - Retrieve output with stream filtering
5. `get_session_stdout`/`get_session_stderr` - Stream-specific output
6. `destroy_session` - Terminate sessions
7. `set_default_session` - Set default for operations

### Session Lifecycle

- Sessions spawn non-interactive shells using system `$SHELL` (no `-i` flag)
- Command execution has 5s timeout with 500ms inactivity threshold
- Event listeners are properly cleaned up after each command execution
- Cleanup uses SIGTERM followed by SIGKILL if needed
- All output logged to filesystem for persistence

## Additional Components

- **`observer/`**: macOS Swift app for visual session monitoring (requires macOS 14.0+)
- Grid and Sidebar view modes for real-time terminal output display
- File-watching based architecture monitors session directories

## Important Notes

- No testing framework currently configured
- ES Module project with TypeScript compilation to `dist/`
- Single dependency: `@modelcontextprotocol/sdk`
- Server communicates via stdin/stdout using MCP protocol

## Stability & Fixes

This server has been debugged and stabilized for reliable operation with Claude Code. Key improvements include:

- **Memory Leak Fix**: Event listeners in `execute()` method are properly cleaned up to prevent memory accumulation
- **TTY Compatibility Fix**: Removed `-i` flag from shell spawning to prevent TTY input/output errors with pipe communication
- **Error Handling**: Added comprehensive try/catch blocks for file operations and buffer management
- **Process Cleanup**: Improved timing of process termination and directory cleanup

For detailed technical information, see `ISSUE_MEMORY_LEAK.md`.