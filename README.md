# XmppDroid

**An open-source XMPP messaging client built with Flutter, with Android as the current implementation and iOS and Web as planned targets.**

XmppDroid is a client-only messaging application. It connects to XMPP servers selected by its users; it does not operate an XMPP server or create hosted accounts.

> **Project status:** Active development. Android is the current implemented platform. iOS and Web are project goals, not yet supported releases. Some features listed below are planned and should not be assumed to be available.

## Download XmppDroid

XmppDroid is available on the Google Play Store.

<a href="https://play.google.com/store/apps/details?id=ng.howdy.xmppdroid">Download XmppDroid on Google Play</a>

*Android version currently available. iOS and Web support are planned.*

## Platform status

| Platform | Status | Notes |
|---|---|---|
| Android | Current implementation | Flutter UI with Android-native Kotlin integration and the Smack XMPP library. |
| iOS | Planned | Requires an iOS-compatible XMPP implementation and platform-specific integration. |
| Web | Planned | Requires browser-compatible XMPP transport, normally XMPP over WebSocket (RFC 7395), and web-compatible storage. |

The repository may contain Flutter-generated platform scaffolding for additional targets. A scaffold directory does not mean that the application is implemented, tested or supported on that platform.

## Features

### Current Android implementation

- Connect to an existing XMPP account using the user's server credentials.
- Contact/roster management.
- One-to-one chat interface.
- Group-chat interface.
- Local chat-history storage using SQLite.
- Android background connection support.

Feature availability and behaviour can vary by release. Consult release notes and the source code before relying on a particular capability.

### Planned features and improvements

- iOS application support.
- Web application support.
- Cross-platform XMPP connection and session layer.
- View and edit XMPP user profiles (vCard).
- Upload, download and display profile pictures.
- Support multiple XMPP accounts.
- Send and receive images, videos, audio and documents.
- OMEMO end-to-end encryption.
- Further improvements to message delivery, synchronization and offline behaviour.

The roadmap will evolve as the project and its contributors grow. Check the repository's Issues and Projects for current priorities.

## Cross-platform direction

The project aims to share as much application code as practical through Flutter while keeping platform-specific responsibilities behind clear interfaces.

The existing Android implementation uses Kotlin, Android services and the Smack XMPP library. That Android-native implementation cannot simply be reused on iOS or in a browser:

- **Android:** The current native XMPP integration is Kotlin-based and uses Smack.
- **iOS:** A separate XMPP implementation compatible with iOS will be required, together with native lifecycle, notification and secure-storage integration.
- **Web:** Browsers do not expose arbitrary TCP sockets to applications. The XMPP server must support XMPP over WebSocket (RFC 7395), or a suitable gateway must be provided. Browser storage and background execution also have different constraints.

A future cross-platform architecture should keep the Flutter-facing application interface consistent while implementing the transport, persistence, notifications and lifecycle behaviour appropriately for each platform. Platform support will only be marked as available after it has been implemented and tested.

## How XmppDroid works

XmppDroid is an XMPP **client**. It does not provide public XMPP server infrastructure or create hosted accounts for users. Users connect with credentials for an existing account on an XMPP server.

Messages and account data are handled according to the connected server's behaviour and the features supported by the client. Chat history is currently stored locally in the Android app's SQLite database. Clearing app data or uninstalling the app may remove locally stored history.

Do not assume that every XMPP extension or security feature is supported. In particular, OMEMO support is on the roadmap and must not be considered available until it has been implemented, tested and documented.

## Technology

Current implementation:

- **Flutter / Dart** — application UI and shared application layer.
- **Kotlin / Android** — Android-native integration and background service functionality.
- **Smack** — XMPP protocol library used by the Android implementation.
- **SQLite** — local chat-history storage in the current Android implementation.

The cross-platform plan may introduce platform-specific XMPP libraries and storage implementations. The project may use additional libraries; refer to dependency manifests and their licences for the complete, current list.

## Getting started

### Requirements

For the current Android implementation, install:

- Flutter SDK compatible with the project's Flutter/Dart constraints.
- Android Studio or Android SDK command-line tools.
- A compatible JDK (the current Android build configuration uses Java 17).
- Git.

Check the repository's Flutter and Gradle configuration files for the exact versions required. These may change as the project is maintained.

### Get the source

```bash
git clone https://github.com/joeadeoye5/xmppdroid.git
cd xmppdroid
```

### Install Flutter dependencies

```bash
flutter pub get
```

### Run on Android

Connect an Android device with USB debugging enabled or start an Android emulator, then run:

```bash
flutter run
```

iOS and Web instructions will be added when their XMPP integrations and platform support are implemented and tested. The presence of `ios/` or `web/` Flutter scaffolding alone does not indicate that those targets are functional.

### Build an Android App Bundle

```bash
flutter build appbundle
```

Build requirements and release-signing configuration may change. Do not publish a build until it has been tested and signed using your own secure release process.

**Never commit passwords, signing keys, API secrets, private server credentials or machine-specific configuration files.**

## Contributing

Contributions are welcome, particularly work that helps move the project towards reliable iOS and Web support. Before making a change, please read [CONTRIBUTING.md](CONTRIBUTING.md). For security-sensitive issues, follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

## Reporting bugs and requesting features

Use the GitHub Issues page once it is available:

- **Bug reports:** Include the app version, platform and OS/browser version, device details where relevant, steps to reproduce, expected behaviour and actual behaviour. Remove or redact passwords, private JIDs, message contents, server addresses and other personal information.
- **Feature requests:** Explain the problem the feature would solve and, where useful, link to the relevant XMPP extension specification.

Please search existing issues before creating a new one.

## Security and privacy

XmppDroid connects to XMPP servers selected by its users. The security properties of a conversation depend on the client implementation, server configuration, transport security and any end-to-end encryption feature actually in use.

Do not assume that a conversation is end-to-end encrypted merely because it uses XMPP or a TLS-protected connection. OMEMO is planned; consult release documentation for the actual security capabilities of a given version.

Please report suspected vulnerabilities privately as described in [SECURITY.md](SECURITY.md). Do not publish exploit details or sensitive user data in public issues.

## Project status and roadmap

XmppDroid is under active development. Features, interfaces and internal APIs may change. Contributions are especially welcome in areas identified as planned or help wanted in the issue tracker.

If you are considering a substantial change, open an issue first so the approach can be discussed before significant work begins.

## Licence

XmppDroid is licensed under the **GNU General Public License v3.0 only (GPL-3.0-only)**. You may copy, modify and redistribute the project under the terms of this licence; distributed modified versions and derivative works must comply with its copyleft requirements. See [LICENSE](LICENSE) for the complete licence text.

Third-party dependencies and assets may be distributed under their own licences. Their terms continue to apply.

<!-- Test contribution: XmppDroid PR workflow -->
