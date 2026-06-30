# CodexBar Design

## Goal

Build a native macOS menu bar-only app named CodexBar that displays Codex usage limits at a glance. The app is written in Swift and SwiftUI, with AppKit used where SwiftUI does not expose enough menu bar control.

The first version focuses on the compact menu bar item:

```text
97%, 21:08
51%, 7/7
```

The top row shows remaining usage for the 5-hour Codex window and its reset time. The bottom row shows remaining weekly usage and its reset date.

## Data Source

The primary data source is the OAuth API path described in `docs/codex.md` from the referenced CodexBar research article:

- Read `~/.codex/auth.json`.
- Extract the ChatGPT/Codex OAuth token.
- Request `GET https://chatgpt.com/backend-api/wham/usage`.
- Parse `rate_limit.primary_window` for the 5-hour window.
- Parse `rate_limit.secondary_window` for the weekly window.

The app treats the API response as the source of truth for `used_percent`, reset timestamp, and window metadata. Displayed remaining percentage is computed as:

```text
remaining_percent = max(0, 100 - used_percent)
```

The first version does not implement CLI RPC or hidden Web Dashboard scraping. Those remain future fallback options if the OAuth endpoint is unavailable.

## App Architecture

The app has four focused modules:

- `CodexBarApp`: SwiftUI app entry point that installs the menu bar extra and owns app lifetime.
- `UsageService`: reads auth, calls the usage endpoint, decodes JSON, and returns a normalized usage snapshot.
- `UsageStore`: observable state object that refreshes usage on a timer and exposes loading, loaded, stale, and error states.
- `MenuBarStatusView`: SwiftUI view rendered inside the menu bar extra label, including the Agent Loop icon and two usage rows.

The app runs without a dock icon and does not create a main window. A menu attached to the status item includes refresh, last updated time, source status, open settings, and quit.

## UI Design

The menu bar item uses the selected A direction: an Agent Loop icon. The icon is intentionally distinct from the Codex menu bar icon while still implying an agent loop or recurring Codex work cycle.

To match the approved mockup:

- Icon sits to the left of the usage text.
- Text sits in two rows to the right of the icon.
- Top row format: `97%, 21:08`.
- Bottom row format: `51%, 7/7`.
- Both rows use the same font size, weight, and color.
- Numeric text uses tabular digits where available.
- The app adapts to light and dark menu bar appearances using system colors.

If data is missing, the menu bar shows a compact placeholder:

```text
--%, --:--
--%, --/--
```

## Refresh Behavior

On launch, the app refreshes immediately. It then refreshes every 60 seconds while running. The menu also exposes a manual Refresh command.

If a refresh fails but a previous snapshot exists, the app keeps showing the last good values and marks the menu details as stale. If there is no previous snapshot, it shows the placeholder.

The app does not write to Codex state, auth files, logs, or caches.

## Permissions And Privacy

Version 1 is a local developer utility and reads `~/.codex/auth.json` directly. Because a sandboxed macOS app cannot freely read this file, the Xcode target should either:

- run without App Sandbox for local distribution, or
- later add a folder picker and security-scoped bookmark flow for a sandboxed build.

The initial implementation chooses the non-sandboxed local utility path for simplicity. The app only reads the auth file and sends the token to `chatgpt.com` for the documented usage endpoint. It does not persist the token elsewhere.

## Error Handling

The app distinguishes:

- missing `~/.codex/auth.json`
- unreadable auth file
- missing token
- network failure
- non-2xx API response
- invalid JSON
- missing rate-limit fields

Errors are visible in the menu details. The menu bar label remains compact and avoids long error text.

## Testing

Unit tests cover:

- auth JSON parsing
- usage JSON decoding
- remaining percentage calculation
- reset time formatting
- reset date formatting
- stale snapshot behavior after refresh failure

UI verification covers:

- menu bar label renders icon plus two rows
- both rows use identical font and color attributes
- placeholder state fits without clipping
- loaded state formats the requested examples correctly

## Out Of Scope For Version 1

- CLI RPC fallback
- hidden Web Dashboard scraping
- credits or code review quota display
- login flow
- App Store sandboxing
- notification alerts
- historical charts
