# ResumeRadar

> Upload your résumé. Radar finds the rest.

### 📱 [**Download the APK**](https://github.com/<your-github-username>/<your-repo-name>/releases/latest/download/ResumeRadar.apk)

*(Link goes live once a GitHub Release with `ResumeRadar.apk` attached is published — see [Releases](#releases) below. Replace `<your-github-username>/<your-repo-name>` above with your actual GitHub path first.)*

Debug build, unsigned — Android will ask you to allow installs from this
source the first time. Requires Android 5.0+ (minSdk 21).

---

## What it is

A native Android app that parses a résumé (PDF), matches it against live job
search results, finds a likely hiring contact per role, and drafts a
first-person outreach email — all on-device, with **no backend server**.
Ported 1:1 from a FastAPI backend (prompts, schemas, ranking rules) into Dart
services that call [Groq](https://groq.com) (text) and
[Tavily](https://tavily.com) (search) directly using your own free API keys.

## Features

- **Résumé parsing** — on-device PDF text extraction (`syncfusion_flutter_pdf`), structured extraction via Groq
- **Job matching** — Tavily search + Groq ranking, filterable by score/work-mode/location, with an auto-inferred or manually chosen discipline (GenAI, ML, backend, full-stack, ...)
- **Outreach drafting** — one call finds a hiring contact and writes a tailored, first-person email; regenerate independently
- **Saved Jobs** — bookmark any match to a dedicated tab, independent of the search that found it
- **Local profile** — save a parsed résumé plus personal details (name, email, phone, target role) for reuse without re-uploading
- **Password-gated keys** — your Groq/Tavily keys are required (no shared demo/backend), and hidden in Account behind a local password (salted SHA-256, never stored in plaintext)

## Architecture

No server anywhere in the request path:

```
lib/
  services/
    groq_client.dart        Groq chat-completions, structured JSON-schema output
    tavily_client.dart      Tavily search, parallel fan-out + de-dupe
    pdf_extractor.dart      On-device PDF text extraction + validation
    job_profiles_data.dart  Discipline list + auto-inference from résumé
    resume_engine.dart      The actual routes: parse / match / draft outreach / regenerate email
  api_client.dart           Thin wrapper the UI calls; resolves the user's saved keys
  storage.dart               All local persistence (keys, password, profile, saved jobs)
```

## Getting started (development)

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) and
an Android SDK (`ANDROID_HOME` set).

```bash
flutter pub get
flutter build apk --debug      # or --release for a signed, optimized build
```

The built APK lands at `build/app/outputs/flutter-apk/app-debug.apk`.

To install directly on a USB-connected device:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## Signing up

On first launch, ResumeRadar asks for:

1. A **Groq API key** — free at [console.groq.com/keys](https://console.groq.com/keys)
2. A **Tavily API key** — free at [app.tavily.com/home](https://app.tavily.com/home)
3. A **local password** — protects viewing your saved keys later in Account; never sent anywhere, stored only as a salted hash

Both API keys are required — there's no backend to fall back to, so requests
go straight from your device to Groq/Tavily.

## Releases

To publish a downloadable APK:

1. `flutter build apk --release` (a release build is signed and much smaller than the debug build used during development)
2. Go to **Releases → Draft a new release** on GitHub, tag it (e.g. `v1.0.0`), and attach the built `.apk` file
3. Publish — the link at the top of this README (once you've filled in your username/repo) will then resolve to that file

## Privacy

Everything — API keys, saved résumé, personal details, saved jobs — stays in
this app's local storage on your device. The only network calls this app
makes are directly to Groq and Tavily using your own keys.
