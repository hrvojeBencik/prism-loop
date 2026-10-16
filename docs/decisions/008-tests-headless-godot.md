# 008: Tests run through headless Godot

Status: approved, 2026-10-16

## Context
The installed gdunit4-test-runner binary supports Linux and Windows only. Development happens on macOS.

## Options considered
1. gdunit4-test-runner binary. Not available on macOS.
2. gdUnit4's command-line script run by headless Godot. Works on every platform.

## Choice
Option 2.

## Reason
It runs the same gdUnit4 tests on macOS without an extra binary.

## Consequences
Every test run starts the Godot binary.
