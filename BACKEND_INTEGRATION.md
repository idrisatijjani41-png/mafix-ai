# MAFIX AI ↔ Cloudflare Worker integration audit

Audit target: Flutter project in this archive and Cloudflare Worker `mafix-ai-backend`.
The archive does not include Worker source code or a Wrangler configuration.

## Cloudflare deployment observed

Initial audit found version **92** receiving 100% of traffic, despite stale source comments
claiming it was not deployed. I corrected the image-model fallback and deployed Worker version
**93** to 100% of traffic on 2026-12-22. The new version reports `VERSION = "10.1"`.

The version 92 bindings observed by name were `GEMINI_API_KEY`, `GEMINI_MODEL`,
`GROQ_API_KEY`, `LIVE_AUTH_TOKEN`, `OPENROUTER_API_KEY`, `TAVILY_API_KEY`, and `WORKER_AI`.
Secret values are intentionally not included here.

## Endpoint contract

| Feature | Method and path | Flutter request fields | Worker response / behavior |
|---|---|---|---|
| Streaming chat | POST `/chat/stream` | `message`, `mode`, `request_id`, `history` | SSE `data:` JSON frames: `status`, `token`, `done`, `error`, `stopped` |
| Stop | POST `/stop` | `request_id` | JSON `{ success, requestId, stopped }` |
| Image generation | POST `/chat/image-generate` | `prompt`, `message`, `mode` | `reply`, `image_base64`, `image_mime_type` |
| Image editing | POST `/chat/image-edit` | above plus `image_base64`/`file_base64`, `mime_type` | `reply`, `image_base64`, `image_mime_type` |
| File analysis | POST `/chat/attachment` | `message`, `file_name`, `mime_type`, `file_base64` or `file_text`, `mode` | `reply` |
| Video understanding | POST `/chat/video` | `message`, `file_name`, `mime_type`, `file_base64`, `mode` | `reply` |
| Research | POST `/chat/search` | `query` or `message`, optional `deep` | `answer`, `results` |
| PDF/document endpoint | POST `/chat/pdf-create` | `title`, `content` | Printable HTML, not a binary PDF |
| Live Voice | WebSocket `/live` | Bearer token; Gemini Live setup and audio frames | Gemini Live WebSocket protocol |
| Health | GET `/health` | none | service name, version and status |

## Integration findings

- The Flutter app uses one shared Worker base URL in `lib/config/backend_config.dart`.
- Streaming chat request fields and SSE frame parsing match the Worker contract.
- Stop requests send `request_id`, which matches `/stop`.
- Image generation/edit requests send the prompt and image fields expected by the Worker.
- File and video analysis send `file_base64`/`file_text` and `mime_type` as expected.
- Research mode is handled inside `/chat/stream` by the Worker grounding layer; the separate `/chat/search` endpoint is available but not required for the current chat UI.
- The app's Live Voice model is `models/gemini-3.8-live`, with 16 kHz PCM input and 24 kHz PCM output. These match Google's published Gemini Live WebSocket example and audio specifications.
- `/chat/pdf-create` currently returns printable HTML. The app must not label this as a generated PDF unless a PDF conversion/export step is added.
- Chat/media endpoints currently use optional authentication unless `REQUIRE_CHAT_AUTH=true`; the Flutter client does not attach a bearer token to those requests.
- `/live` requires `LIVE_AUTH_TOKEN`. The current CI embeds this shared token into the APK through `--dart-define`, so it can be extracted from the installed app. This is a security limitation, not a protocol mismatch.

## Backend issue requiring a Worker-side correction

The downloaded Worker source uses the fallback image model ID `gemini-3.1-flash-lite-image`.
Cloudflare version 92 does not show a `GEMINI_IMAGE_MODEL` binding, so the fallback is relevant.
Google's current Gemini API documentation identifies the image model as **`gemini-3.1-flash-image`**.
Correct the Worker fallback (or set `GEMINI_IMAGE_MODEL` to that documented ID) before relying on image generation/editing.

References:
- [Gemini API image generation quickstart](https://ai.google.dev/gemini-api/docs/get-started)
- [Gemini Live WebSocket quickstart](https://ai.google.dev/gemini-api/docs/live-api/get-started-websocket)
