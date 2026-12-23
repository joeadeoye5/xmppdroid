# Security Policy

Security is important to XmppDroid and its users. We appreciate responsible reports that help us identify and resolve vulnerabilities.

## Supported versions

XmppDroid is currently under active development. Until a formal release-support policy is published, security fixes will generally be prioritised for the latest maintained version and the active development branch.

Older releases may not receive security updates. Users should update to the latest official release when one is available.

## Reporting a vulnerability

**Please do not report security vulnerabilities through public GitHub Issues, public discussions or social media.**

Use the repository's GitHub private vulnerability reporting feature if it is enabled.

If private vulnerability reporting is unavailable, contact the maintainers privately using the security contact published in the repository's GitHub security policy or project profile. Add a dedicated security contact before making the repository public if private vulnerability reporting will not be enabled.

Do not publish the vulnerability details until the maintainers have had a reasonable opportunity to investigate and prepare a fix.

Please include, where possible:

- A concise description of the vulnerability.
- The affected version, commit or component.
- The affected platform (Android, iOS or Web), if applicable.
- Steps to reproduce the issue.
- The potential impact and realistic attack scenario.
- Proof-of-concept material, if safe to provide.
- Any suggested mitigation.

Please avoid sending real users' credentials, private keys, message contents or other personal data. Use test accounts and sanitised examples.

## What to report

Examples of issues worth reporting privately include:

- Authentication or session-handling weaknesses.
- Exposure of passwords, tokens, private keys or sensitive local data.
- Incorrect TLS certificate validation or insecure transport configuration.
- Message confidentiality or integrity failures.
- OMEMO implementation, key-management or trust-verification vulnerabilities, once that feature exists.
- Unsafe file handling or media-transfer vulnerabilities.
- Vulnerabilities in Android services, exported components, storage or inter-process communication.
- iOS keychain, app lifecycle or notification-related security weaknesses.
- Web storage, browser-origin, cross-site scripting or WebSocket security weaknesses.
- Dependency vulnerabilities that create a meaningful risk to XmppDroid users.

A normal bug, crash or feature request that does not create a security risk should be reported through the public issue tracker.

## Response and disclosure

The maintainers will acknowledge reports as soon as reasonably possible, investigate the issue, and work with the reporter on an appropriate fix and disclosure timeline.

Please allow time for investigation and a release before disclosing an exploitable issue publicly. Coordinated disclosure helps protect users who have not yet updated.

The project does not currently promise a specific response or remediation time. This policy may be updated as the maintainer team and project processes mature.

## Security limitations and user guidance

XmppDroid is an XMPP client and does not control the security practices of the XMPP servers to which users connect.

- Use a trusted XMPP service and protect your account credentials.
- Keep the application and device/browser updated.
- Do not treat TLS-protected server connections as equivalent to end-to-end encryption.
- Do not assume OMEMO is available unless the specific installed release explicitly documents and implements it.
- Avoid sharing diagnostic logs that contain JIDs, server details, message contents or authentication information.

Security reports and fixes are welcome. Thank you for helping keep XmppDroid and its users safer.
