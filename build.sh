#!/bin/zsh
# Usage: ./build.sh [Debug|Release]
cd "$(dirname "$0")"
CONFIG=${1:-Debug}
xcodebuild -project boringNotch.xcodeproj -scheme boringNotch -configuration $CONFIG -derivedDataPath ./build build 2>&1 | grep -E "error:|warning: unre|BUILD (SUCCEEDED|FAILED)" | grep -v DVT
exit ${pipestatus[1]}
