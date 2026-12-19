#!/bin/sh
# 크롬 시티 실행. --shot 을 붙이면 자동 촬영 후 종료(shots/)
cd "$(dirname "$0")"
exec /Applications/Godot.app/Contents/MacOS/Godot --path . "$@"
