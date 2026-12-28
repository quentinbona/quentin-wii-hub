# Design foundations

Wii Hub adapts the [QB Design System](https://github.com/quentinbona/qb-design-system/blob/master/DESIGN.md) to native SwiftUI. The app runs offline with local fonts and has no CSS dependency. GitHub renders the Markdown body in the reader’s chosen theme. The [SVG masthead](docs/masthead.svg) carries the same palette and typography as the app.

| Role | Value |
| --- | --- |
| Background and surface | Paper `#f3f0e8`, ivory `#faf8f2` |
| Text and metadata | Navy `#17233c`, slate `#626879` |
| Action and focus tint | Wine `#7a3045` |
| Rules and inset surfaces | Sand `#cbc5b8`, muted paper `#ede9df` |
| Headings | Newsreader with Georgia fallback |
| Interface | Space Grotesk with Arial fallback |
| Addresses, logs and section labels | System monospace |

Use thin rules, square surfaces and spacing in four-point increments. Keep primary actions visually distinct. Pair color with text for status and error messages. Preserve keyboard navigation and native control semantics. Keep decorative motion out of transfer and connection states.

The SwiftUI palette lives in [Hub.swift](Launcher/Hub.swift). The [icon drawing](Launcher/Icon.swift) and masthead share a remote and radio-wave motif.
