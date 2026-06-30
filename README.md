# CodexBar

CodexBar is a native macOS menu bar utility that shows Codex usage limits.

## Data Source

CodexBar reads `~/.codex/auth.json`, extracts the ChatGPT/Codex access token, and requests:

```text
GET https://chatgpt.com/backend-api/wham/usage
```

It displays the remaining percentage for the primary 5-hour window and the secondary weekly window.

## Build

```bash
swift build
```

## Test

```bash
swift test
```

## Run

```bash
swift run CodexBarApp
```

The app runs as an accessory menu bar app and does not write to Codex state, logs, auth files, or caches.
