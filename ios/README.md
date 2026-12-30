# Backspace for iPadOS

This directory contains the native SwiftUI iPadOS client.

## Current implementation

- Native SwiftUI login screen
- Server URL and session token persistence
- REST API client for login, spaces, channels, channel history, and sending messages
- Three-column iPad workspace layout

The client talks directly to a Backspace server using its documented REST API. It does not embed the web client.

## Current limitations

This is an early native client foundation, not feature parity with the full Backspace web/desktop clients. WebSocket live updates, direct messages, voice/video, uploads, reactions, search, moderation, and the rest of the Backspace feature set are not implemented yet.

## Build

The GitHub Actions workflow generates the Xcode project with XcodeGen, builds for iPadOS, and packages an unsigned IPA artifact.
