#!/bin/zsh
set -e
cd "$(dirname "$0")"
swiftc -O -swift-version 5 main.swift -o KeyboardCleaner
echo "빌드 완료: ./KeyboardCleaner"
