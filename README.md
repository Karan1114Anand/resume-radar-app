<p align="center">
  <img src="docs/branding/logo.png" width="120" alt="ResumeRadar logo">
</p>

<h1 align="center">ResumeRadar</h1>
<p align="center"><em>Upload your résumé. Radar finds the rest.</em></p>

<p align="center">
  <a href="https://github.com/Karan1114Anand/resume-radar-app/releases/latest"><img src="https://img.shields.io/github/v/release/Karan1114Anand/resume-radar-app?label=release" alt="Latest release"></a>
  <a href="https://github.com/Karan1114Anand/resume-radar-app/releases"><img src="https://img.shields.io/github/downloads/Karan1114Anand/resume-radar-app/total" alt="Total downloads"></a>
  <img src="https://img.shields.io/badge/platform-Android%207.0%2B-3DDC84" alt="Android 7.0+">
  <img src="https://img.shields.io/badge/built%20with-Flutter-02569B" alt="Flutter">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://github.com/Karan1114Anand/resume-radar-app/releases/latest"><b>Download the APK</b></a>
</p>

ResumeRadar is an Android app that reads your résumé, finds current openings that fit it, works out who is likely to be hiring for each one, and drafts a short email to that person. It runs entirely on your phone. There is no server: the app talks to [Groq](https://groq.com) for language tasks and [Tavily](https://tavily.com) for web search, using API keys you provide.

## Screenshots

These images are rendered from the app's own screens with sample data (a made-up résumé, jobs and keys). They are not captured on a device. `test/screenshots_test.dart` regenerates them.

<p align="center">
  <img src="docs/screenshots/signup.png" width="220" alt="Sign up">
  <img src="docs/screenshots/home.png" width="220" alt="Home">
  <img src="docs/screenshots/results.png" width="220" alt="Matches">
  <img src="docs/screenshots/saved.png" width="220" alt="Saved jobs">
  <img src="docs/screenshots/profile.png" width="220" alt="Profile">
  <img src="docs/screenshots/account.png" width="220" alt="Account">
</p>

## Features

- Reads a PDF résumé on the device and extracts a structured profile.
- Shows only listings dated within the past week, month (default) or year.
- Searches live listings and ranks them against your profile, with filters for score, work mode and location.
- Picks a discipline (GenAI, ML, backend, full-stack and more) automatically, or lets you pick or type up to four.
- Finds a likely hiring contact and drafts a first-person outreach email you can regenerate.
- Saves jobs to their own tab, and keeps your profile and contact details for next time.

## Install

1. Open the [latest release](https://github.com/Karan1114Anand/resume-radar-app/releases/latest) on your phone.
2. Download `ResumeRadar-v1.0.2-arm64-v8a.apk`. Most phones from the last several years use this one. Older 32-bit phones need the `armeabi-v7a` file.
3. Optional: check the file against the SHA-256 listed in the release notes (`sha256sum <file>` on a computer).
4. Open the downloaded file. If Android blocks it, allow installs from your browser or file manager when prompted, then try again.
5. Launch ResumeRadar.

Requires Android 7.0 or newer.

Upgrading from the v1.0.0 release: install over it and unlock with your password once. Your keys are encrypted on that first unlock. If you ran the September debug build, uninstall it first, because that build was signed with a different key.

## First run

1. Create a free Groq key at [console.groq.com/keys](https://console.groq.com/keys).
2. Create a free Tavily key at [app.tavily.com](https://app.tavily.com/home).
3. Paste both into the sign-up screen and choose a local password. It encrypts your keys, and the app asks for it each time you open it. There is no recovery if you forget it.
4. On Home, pick your résumé PDF and tap Analyze résumé. Check the parsed profile and continue.
5. Pick cities and a discipline, then run the search. Open a match to see its contact and draft email.

Both keys are required because there is no backend to fall back on. Free tiers have rate limits, so a busy search can ask you to wait a few minutes.

## Build from source

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.35 or newer) and the Android SDK.

```bash
git clone https://github.com/Karan1114Anand/resume-radar-app.git
cd resume-radar-app
flutter pub get
flutter run                      # debug on a connected device
flutter build apk --release      # needs signing, see below
```

Without `android/key.properties` the release build falls back to the debug key, which is fine for local testing. To sign your own build, create a keystore and add `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. The file is gitignored.

## Download counts

`scripts/download_stats.sh` prints GitHub's APK download count per release. The app sends no analytics.

## Architecture

```
lib/
  main.dart               app shell, bottom navigation
  api_client.dart         what the screens call; loads saved keys
  storage.dart            encrypted key storage, password verifier, profile, saved jobs
  models.dart             résumé profile, job, contact, email models
  theme.dart              palette and text styles
  services/
    resume_engine.dart    parse, match, draft outreach, regenerate email
    groq_client.dart      Groq chat completions with JSON-schema output
    tavily_client.dart    Tavily search, parallel queries, de-duplication
    pdf_extractor.dart    PDF text extraction and validation
    job_profiles_data.dart discipline list and inference
  screens/ widgets/       UI
```

## Privacy and security

Keys are encrypted under your password (AES-256-GCM, key derived with PBKDF2) before going into Android Keystore-backed storage, and you unlock once per app launch. A rooted phone can still read them from memory while the app is unlocked. Your résumé, profile and saved jobs stay on the device. The only network calls go to Groq and Tavily, over HTTPS. Résumé text is included in the requests you trigger, so it is subject to those services' policies. See [SECURITY.md](SECURITY.md) for details and limits.

## License

MIT. See [LICENSE](LICENSE).
