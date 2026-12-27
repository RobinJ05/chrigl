# chrigl

This is a personal project, do not expect frequent updates!

A minimal, native macOS launcher that does three things and nothing else:

- **Launch applications** — fuzzy search installed apps, Enter to open.
- **Calculate** — arithmetic, functions, precedence, evaluated as you type.
- **Calculate time and dates** — `14:35 + 2h45m`, `09:30 - 17:45`, `today + 14 days`.

No accounts, no network, no telemetry, no plugins. Everything runs locally.

## Requirements

- macOS 26.7.2 or newer
- Xcode 27 or newer

## Build and run

Open `chrigl.xcodeproj` in Xcode and press Run, or from the command line:

```sh
xcodebuild -scheme chrigl -configuration Debug -destination 'platform=macOS' build
open ~/Library/Developer/Xcode/DerivedData/chrigl-*/Build/Products/Debug/chrigl.app
```

## Known console messages

When running from Xcode, macOS may log lines such as
`connection to service named com.apple.linkd.autoShortcut` and
`Error registering app with intents framework`. At launch, AppKit tries to
register every app with App Intents; the App Sandbox denies that XPC connection
for apps without App Intents support, and chrigl doesn't use App Intents. These
are harmless system diagnostics, not launcher errors. Don't add a sandbox
exception for that service.

## Status

Application launching and calculations are implemented; time/date calculations are next.
The spec lives in [SPEC.md](SPEC.md), contributor notes in [AGENTS.md](AGENTS.md), and calculator
architecture and extension rules in [docs/calculations.md](docs/calculations.md).

## License

MIT — see [LICENSE](LICENSE).
