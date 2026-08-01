#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECK_BINARY="$ROOT_DIR/.build/CommandIslandChecks"

mkdir -p "$ROOT_DIR/.build"

swiftc \
  -parse-as-library \
  -target arm64-apple-macosx14.0 \
  "$ROOT_DIR/Sources/CommandIsland/Models/TrainingModule.swift" \
  "$ROOT_DIR/Sources/CommandIsland/Models/VimLesson.swift" \
  "$ROOT_DIR/Sources/CommandIsland/Models/TrainingStatistics.swift" \
  "$ROOT_DIR/Sources/CommandIsland/Services/VimMotionEngine.swift" \
  "$ROOT_DIR/Sources/CommandIsland/Services/ShellCommandRunner.swift" \
  "$ROOT_DIR/Tests/CommandIslandChecks/main.swift" \
  -o "$CHECK_BINARY"

"$CHECK_BINARY"
