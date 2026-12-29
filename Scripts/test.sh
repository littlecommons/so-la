#!/bin/sh
set -eu
project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# Compile directly: no Xcode or Swift Testing plugin is required.
test_dir=$(mktemp -d /tmp/note-garden-tests.XXXXXX)
trap 'rm -rf "$test_dir"' EXIT
swiftc "$project_dir"/NoteGarden/Core/*.swift "$project_dir/Tests/NoteGardenCoreTests/PracticeTests.swift" -o "$test_dir/CoreChecks"
"$test_dir/CoreChecks"
