# Security

## Reporting a problem

Please open a private security advisory on GitHub (Security tab, "Report a
vulnerability") or email Karan1114anand@gmail.com. Don't post exploit details in a public issue.

## How the app handles sensitive data

- Groq and Tavily API keys are encrypted with AES-256-GCM before they are written to `flutter_secure_storage` (Android Keystore backed). The encryption key is derived from your password with PBKDF2-HMAC-SHA256 (150,000 rounds, random per-install salt) using the `cryptography` package. Without the password the stored values are unreadable, even to someone who copies the app's data from a rooted phone.
- The password is also stored as a separate PBKDF2 verifier hash with its own salt, only to check what you type. The encryption key is never stored.
- You enter the password once each time the app opens. Decrypted keys and the derived key stay in memory for that session only. Keys saved in plaintext by earlier builds are encrypted the first time you unlock after updating.
- All network traffic is HTTPS to api.groq.com and api.tavily.com. Cleartext traffic is disabled and Android backups are turned off.
- Résumé text is sent to Groq and Tavily as part of requests you trigger. Nothing is sent anywhere else, and the app has no analytics or backend.

## Known limits

- While the app is unlocked the keys are in process memory, and a rooted phone (or a debugger) can read that. Encryption at rest cannot protect against that. A short or guessable password can also be brute-forced offline against the stored data, so pick a strong one.
- There is no password recovery. If you forget it, reset the keys by clearing the app's data and signing up again.
- The keys are yours, so a lost or rooted phone exposes them. Revoke them in the Groq and Tavily consoles if that happens.
- The release is signed with a self-managed key. Compare the SHA-256 in the release notes before installing.
