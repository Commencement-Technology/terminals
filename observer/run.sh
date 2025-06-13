#!/bin/bash

echo "Building Terminal Observer..."
swift build

if [ $? -ne 0 ]; then
    echo "❌ Build failed"
    exit 1
fi

echo "✅ Build successful"
echo "Starting Terminal Observer..."
echo "Monitoring: /tmp/mcp-terminals/"
echo
echo "Console output:"

# Run directly and show output
./.build/debug/TerminalObserver
