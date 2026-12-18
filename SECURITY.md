# Security

## Reporting a problem

Please open a private security advisory on GitHub (Security tab, "Report a
vulnerability") or email Karan1114anand@gmail.com. Don't post exploit details in a public issue.

## How the app handles sensitive data

- Groq and Tavily API keys are stored with `flutter_secure_storage` (Android Keystore backed). Earlier builds kept them in SharedPreferences; they are moved over on first launch.
- The Account password only gates viewing the saved keys. It is stored as a salted PBKDF2-HMAC-SHA256 hash (100,000 rounds). It does not encrypt anything, so someone with root access to the phone can still read the keys.
- All network traffic is HTTPS to api.groq.com and api.tavily.com. Cleartext traffic is disabled and Android backups are turned off.
- Résumé text is sent to Groq and Tavily as part of requests you trigger. Nothing is sent anywhere else, and the app has no analytics or backend.

## Known limits

- The keys are yours, so a lost or rooted phone exposes them. Revoke them in the Groq and Tavily consoles if that happens.
- The release is signed with a self-managed key. Compare the SHA-256 in the release notes before installing.
