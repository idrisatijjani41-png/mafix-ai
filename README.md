# MAFIX AI

MAFIX AI is a Flutter Android assistant connected to the Cloudflare Worker backend. The retired Cartoon Automation feature family has been removed from this app. General AI video understanding in chat remains available.

## App capabilities

- Streaming chat at `POST /chat/stream` (SSE).
- Stop generation at `POST /stop`.
- Image generation and editing at `POST /chat/image-generate` and `POST /chat/image-edit`.
- File analysis at `POST /chat/attachment`; video understanding at `POST /chat/video`.
- Live voice over the `/live` WebSocket relay.
- Local chat history, Firebase Authentication, speech input and text-to-speech.

## Backend configuration

The Worker base URL is defined once in `lib/config/backend_config.dart`. Chat and Live Voice both use that shared setting. The Cloudflare Worker is managed separately from this Flutter repository; this ZIP does not contain the Worker source. Do not put provider API keys in the Flutter app.

The Live Voice client currently expects the build-time value `MAFIX_LIVE_TOKEN`; CI reads it from the GitHub Actions secret `LIVE_AUTH_TOKEN`. This value is embedded in the compiled client and should be treated as extractable. For production hardening, replace the shared client token with short-lived user/session credentials validated by the Worker.

## Build

```bash
flutter pub get
flutter analyze
flutter build apk --release --dart-define=MAFIX_LIVE_TOKEN="$LIVE_AUTH_TOKEN"
```

The GitHub Actions workflow builds a release APK and uploads it as an artifact.

## Build workflow note

The repository archive does not include Gradle Wrapper files. GitHub Actions now installs
Gradle 9.3.1 and generates the Android wrapper before running the Flutter build. For a local
build, generate the wrapper from the `android/` directory with Gradle 9.3.1 before running
`flutter build apk`.
