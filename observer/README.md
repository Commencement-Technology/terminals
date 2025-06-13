# Terminal Observer

A macOS app for monitoring terminal sessions via file watching with both sidebar and grid views.

## Overview

Terminal Observer displays terminal sessions by monitoring files in `/tmp/mcp-terminals/`. Each session directory contains:

- `metadata.json` - Session information (id, shell, status, etc.)
- `output.log` - Live terminal output

## Features

### 🎛️ **Dual View Modes**
- **Sidebar View** - Traditional list with detailed terminal display
- **Grid View** - All sessions visible simultaneously in a smart grid layout

### 📊 **Smart Grid Layout**
- **1 session** → Full width
- **2-4 sessions** → 2 columns  
- **5+ sessions** → 3 columns
- **Auto-adjusting** as sessions are added/removed

### 🎨 **Terminal Display**
- **Color-coded output** - Commands in blue, errors in red, prompts in gray
- **Monospace font** with proper terminal formatting
- **Auto-scroll** with manual override (per session in grid mode)
- **Text selection** for copying output

### ⚡ **Session Management**
- **Real-time monitoring** - Updates every 500ms
- **Individual session removal** - Delete specific sessions
- **Bulk cleanup** - Clear all sessions at once
- **Status indicators** - Green (running) / Red (stopped)

### ⌨️ **Keyboard Shortcuts**
- **`g`** - Toggle between grid and sidebar view
- **`c`** - Clear all sessions (with confirmation)
- **`r`** - Refresh/rescan session files
- **`d`** - Delete selected session (sidebar mode)

### 🧹 **File Management**
- **Safe cleanup** - Remove session files without affecting MCP functionality
- **Auto-recreation** - Active MCP sessions recreate files automatically
- **Confirmation dialogs** - Prevent accidental deletion

## Usage

```bash
./run.sh
```

### View Modes

**Grid View** (Default)
- See all sessions at once in a tiled layout
- Perfect for monitoring multiple terminals simultaneously
- Individual controls per session (auto-scroll, delete)

**Sidebar View**
- Traditional single-session detailed view
- Better for focusing on one session at a time
- Full-size terminal display

### Session Management

**Creating Sessions** (via MCP tools):
```bash
# Sessions are created by the MCP terminals tool
# They automatically appear in the observer
```

**Deleting Sessions**:
- **Grid mode**: Click X button on any session
- **Sidebar mode**: Select session and press `d`
- **All sessions**: Press `c` or use toolbar menu

## Requirements

- macOS 14.0+
- Swift 5.9+

## File Structure

The app monitors this directory structure:

```
/tmp/mcp-terminals/
├── session-1234/
│   ├── metadata.json      # Session info
│   └── output.log         # Live terminal output
└── session-5678/
    ├── metadata.json
    └── output.log
```

## Architecture

**File-Based Design**:
- ✅ **Clean separation** - MCP server handles terminals, app handles display
- ✅ **Simple monitoring** - Pure file I/O, no complex protocols
- ✅ **Language agnostic** - Any tool can read/write these files
- ✅ **Reliable** - File watching more stable than process communication

**Real-Time Updates**:
- Polls session directories every 500ms
- Displays new output as it's written to files
- Automatically discovers new sessions
- Handles session cleanup gracefully

## Integration

Works seamlessly with the MCP terminals tool:
- **Sessions created** by MCP appear automatically
- **Commands executed** via MCP show up in real-time  
- **Session deletion** in observer cleans up files safely
- **Active sessions** recreate files immediately if removed

The Terminal Observer provides a visual interface for any system that writes terminal session data to the `/tmp/mcp-terminals/` directory structure.
