# Contributing to XmppDroid

Thank you for your interest in contributing to XmppDroid! Contributions of all sizes are welcome, from fixing a typo to implementing a major feature.

This document explains how to report issues, propose changes and submit contributions.

## Before you start

1. Read the project [README](README.md) to understand what XmppDroid does and its current platform status.
2. Check the existing Issues and Pull Requests to avoid duplicating work.
3. For a substantial feature or architectural change, open an issue first and discuss the proposed approach.
4. For security vulnerabilities, **do not open a public issue**. Follow [SECURITY.md](SECURITY.md).

By contributing, you agree that your contributions will be licensed under the project's GPL-3.0-only licence, if that licence is confirmed for the public repository. See [LICENSE](LICENSE).

## Ways to contribute

You can help by:

- Reporting reproducible bugs.
- Improving documentation.
- Adding or improving automated tests.
- Fixing defects and improving performance.
- Improving accessibility and the user interface.
- Helping design and implement iOS and Web support.
- Implementing roadmap features.
- Reviewing open pull requests and providing constructive feedback.

If you are new to the project, look for issues labelled `good first issue` or `help wanted` once those labels are available.

## Development setup

For the current Android implementation:

1. Install Git, Flutter, the Android SDK and a compatible JDK.
2. Clone the repository:

   ```bash
   git clone https://github.com/joeadeoye5/xmppdroid.git
   cd xmppdroid
   ```

3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. Connect an Android device or start an emulator.
5. Run the app:

   ```bash
   flutter run
   ```

Check the README and project configuration for the exact SDK and tool versions. iOS development will additionally require macOS and Xcode. Web development instructions will be added when the web XMPP integration is ready.

## Cross-platform architecture guidance

The goal is to share Flutter application code without pretending that every platform has identical capabilities.

- Keep platform-specific XMPP transport and lifecycle code behind well-defined interfaces.
- Avoid putting Android-only APIs or assumptions in shared Dart UI and business logic.
- Do not assume the Android Smack/Kotlin implementation can be reused directly on iOS or Web.
- For Web, account for the browser networking model; XMPP over WebSocket (RFC 7395) is the expected transport direction unless the project adopts another documented approach.
- Use platform-appropriate secure credential storage and local persistence.
- Document platform-specific limitations, permissions and setup requirements.
- Test behaviour on each platform before describing it as supported.

A proposal that changes the shared XMPP abstraction, message model, persistence model or account lifecycle should be discussed with maintainers before implementation.

## Branching and commit guidance

- Create a focused branch from the project's designated development branch.
- Use a descriptive branch name, for example:
  - `feature/ios-xmpp-transport`
  - `feature/web-xmpp-transport`
  - `fix/roster-refresh`
  - `docs/build-instructions`
- Keep each pull request focused on one logical change.
- Write clear commit messages that explain the change.
- Avoid unrelated formatting or refactoring in a feature pull request.

The maintainers will identify the default development branch and document any project-specific branching rules in the repository.

## Code expectations

- Follow the existing project structure and conventions.
- Keep Flutter/Dart UI code and native platform code appropriately separated.
- Avoid introducing unnecessary dependencies.
- Handle errors and connection-state changes explicitly.
- Consider offline behaviour, reconnects and application lifecycle changes.
- Avoid blocking the UI thread.
- Add or update tests when practical.
- Update documentation when behaviour, setup or configuration changes.

For XMPP-related work:

- Prefer standards-based behaviour and consult the relevant XMPP Extension Protocol (XEP) where applicable.
- Do not claim support for an XEP until the implementation has been tested and its supported behaviour documented.
- Consider interoperability with different XMPP server implementations.
- Do not weaken TLS or certificate validation to make a connection succeed.
- Treat authentication data, message contents, JIDs and server details as sensitive.

For encryption-related work, including OMEMO:

- Do not invent or implement cryptographic primitives.
- Use established, reviewed libraries and protocol specifications.
- Do not silently downgrade security or bypass trust checks.
- Include tests for key handling, device changes, failures and interoperability where applicable.
- Discuss the design with maintainers before starting a substantial security-sensitive implementation.

## Tests and checks

Before submitting a pull request, run the checks relevant to your change. At minimum, where applicable:

```bash
flutter analyze
flutter test
```

For Android-specific changes, also build the Android application:

```bash
flutter build apk
```

As iOS and Web support are implemented, add and document the corresponding platform build and test checks. Do not claim a platform build passed unless it was actually run.

If a check cannot be run, state that clearly in the pull request and explain why.

## Pull request process

1. Push your branch to your fork.
2. Open a pull request against the repository's designated development branch.
3. Explain the problem and the proposed solution.
4. Link related issues.
5. List the important changes.
6. Describe tests performed and their results, including the platform(s) tested.
7. Include screenshots or a short recording for visible UI changes, where useful. Ensure they contain no real credentials or private conversations.
8. Identify any migration, configuration, compatibility or platform-specific impact.

A maintainer may request changes, ask questions or suggest a different implementation. Please keep discussion respectful and update the pull request as needed.

Submitting a pull request does not guarantee that it will be merged. Maintainers consider correctness, maintainability, security, project direction and compatibility.

## Bug reports

A useful bug report includes:

- XmppDroid version or commit.
- Platform and OS/browser version.
- Device model and browser details, if relevant.
- Steps to reproduce.
- Expected result.
- Actual result.
- Relevant logs with secrets and personal data removed.

Never attach unredacted chat logs, passwords, authentication tokens, private keys or personal conversations.

## Feature requests

Explain the user problem, the desired behaviour and why it would be useful. For XMPP protocol features, include the relevant XEP or standards reference when known.

For large changes, discuss the design before submitting a large implementation.

## Community standards

Be respectful, patient and constructive. Critique ideas and code, not people. Harassment, discrimination, personal attacks and abusive behaviour are not acceptable.

## Questions

If you are unsure where to begin, open a discussion or an issue once the repository's discussion and issue features are enabled. A concise question with relevant technical context is easier to answer.
