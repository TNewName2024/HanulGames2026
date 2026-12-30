#!/bin/bash
set -eu
cd "$(dirname "$0")"
godot --headless --import
godot --headless --export-release Web index.html
