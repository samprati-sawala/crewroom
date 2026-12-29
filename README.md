# CrewRoom

A cross-platform **multi-agent voice workspace** built with Flutter for **Android, iOS, Windows, macOS, and Web**.

Talk to a team of AI specialists — **Mira** (Product Strategist), **Kabir** (Creative Director), **Nora** (Research Analyst), and **Devon** (Ops & Planning Lead) — or add your own custom teammates with unique personas, accent colors, and Gemini voices.

> Built 100% from scratch with original code, personas, and studio avatars under the MIT License.

## Features

- **Cross-Platform Native UI**: Adaptive layout built with Flutter Material 3 — split stage + live transcript on Windows/macOS/tablets, ergonomic horizontal crew strip + transcript on phones.
- **Smart Voice & Text Routing**:
  - Tap a teammate tile to focus them.
  - Mention a name at the start (e.g., `"Kabir, pitch three launch hooks"`).
  - Say `"team"` / `"everyone"` or tap **Standup** to hear from the whole crew in sequence.
- **Gemini API + Zero-Config Demo Mode**:
  - Works immediately in **Demo Mode** with no API key required.
  - Add your own Gemini API key in **Settings** (stored locally via platform secure storage — Keychain, Keystore, Windows Credential Manager, or Web storage) to enable live stateful multi-turn replies (`gemini-helium`, `gemini-4-neon`, or `gemini-3.5-flash-lite`) via the **Gemini Interactions API**.
- **Two Voice Engines**:
  - **Gemini TTS** (`gemini-3.8-flash-lite-tts`) with distinct per-agent voices (`Kore`, `Puck`, `Zephyr`, `Charon`, etc.) and expressive style metadata.
  - **Device Speech** fallback (`flutter_tts`) + on-device speech-to-text (`speech_to_text`).
- **Custom Teammates**: Add, edit, and remove custom agents right inside the app (long-press a custom tile to edit or remove).
- **Keyboard Shortcuts**: `Enter` to send, `Esc` to stop speaking / cancel the current turn.

## Getting Started

### Prerequisites
- [Flutter 3.50+](https://docs.flutter.dev/get-started/install) (Dart 3.14+)
- Optional: a [Gemini API key](https://aistudio.google.com/apikey) pasted inside **Settings** (never commit keys to source control).

### Run Locally

```bash
git clone https://github.com/samprati15/crewroom.git
cd crewroom
flutter pub get

# Run on your connected phone, desktop, or browser
flutter run -d chrome      # Web
flutter run -d windows     # Windows
flutter run -d macos       # macOS
flutter run -d android     # Android
flutter run -d ios         # iOS (on macOS with Xcode)
```

### Build Releases

```bash
flutter build apk --release        # Android APK
flutter build windows --release    # Windows desktop app
flutter build macos --release      # macOS desktop app
flutter build web --release        # Static web build
```

Prebuilt artifacts for **Android**, **Windows**, **macOS**, and **Web** are also built automatically by [GitHub Actions](.github/workflows/build.yml) on every push to `main` and attached to GitHub Releases on `v*` tags.

## Project Structure

```text
lib/
├── main.dart
├── domain/models/
│   ├── crew_agent.dart         # Default & custom teammate definitions
│   ├── chat_message.dart       # Transcript messages
│   └── app_settings.dart       # Voice engine, model, and language settings
├── data/
│   ├── services/
│   │   ├── gemini_service.dart # Gemini Interactions API & TTS REST client
│   │   ├── voice_service.dart  # Speech-to-text, WAV playback & device TTS
│   │   └── storage_service.dart# Secure key storage + shared_preferences
│   └── repositories/
│       └── crew_repository.dart# Routing, per-agent memory & demo mode
└── ui/
    ├── core/theme.dart
    └── features/
        ├── room/               # RoomViewModel, RoomScreen, AgentTile, TranscriptPanel
        └── settings/           # SettingsSheet, AgentEditorDialog
```

## Verify

```bash
flutter analyze
flutter test
```

## License

[MIT](LICENSE)
