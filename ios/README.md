# Backspace for iOS

This directory contains the first native iOS shell for Backspace. It is a SwiftUI
application that hosts the existing Backspace mobile web client in WKWebView,
so the server, authentication, messaging, and existing mobile UI remain shared
with the web version instead of being reimplemented in a second codebase.

## Build

Requirements: Xcode 16.4 or newer and XcodeGen.

```sh
cd ios
xcodegen generate
xcodebuild -project Backspace.xcodeproj -scheme Backspace \
  -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

The GitHub Actions workflow at .github/workflows/ios.yml builds an unsigned
IPA artifact on pushes that touch ios/. The artifact must be signed with a
valid Apple development certificate before iOS will install it.

## Current scope and limitations

- Enter and remember the URL of a self-hosted Backspace instance.
- Reuse the existing mobile web client and its authentication/session storage.
- Camera and microphone access are requested through iOS WebKit permissions.
- File selection and ordinary web navigation are handled by WebKit.
- The app does not host a Backspace server; an instance URL is required.
- iOS screen broadcasting needs a ReplayKit Broadcast Upload Extension and
  native integration. It is not implemented in this initial shell.
- Push notifications and native CallKit integration are also future work.

The supported installable PWA remains available in Safari while native features
are developed.
