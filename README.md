# FlipStats

An iOS app to keep score in the card game Flip 7 and track statistics across games. The UI is in German.

## Features

- **Spieler**: create, rename and delete players (deleted players stay visible by name in past games).
- **Avatare**: pick a predefined emoji, any emoji, Memoji sticker or Genmoji from the emoji keyboard, a photo, or an image generated from a description with Image Playground (iOS 18.1+ with Apple Intelligence). Background colors and a random option included; without an avatar, the initials are shown.
- **Spiele**: start a game, pick the players and set their play order by drag and drop. Set the target score (200 by default).
- **Runden**: enter the points of every player per round. Totals, standings and progress to the target score update automatically. Tap a round in the table to edit or delete it. The player who begins the round is highlighted; it's the next one in play order every round.
- **Anzeigetafel**: turn the iPhone to landscape in a game to see everyone's total in big numbers.
- **Totenköpfe**: give players one or more skulls per round when they did something bad. Skulls stay with a player over the following rounds until they get removed in a later round. The round table logs which skulls were received or removed in each round, the standings show the current ones; they don't change the points.
- **Spielende**: once someone reaches the target score, the app offers to finish the game. Ties count as a win for every leader.
- **Statistik**: games, wins, points, average points per game, skulls received, and win rate per player, sortable by each metric. Only finished games count.
- **Dark mode**: follows the system setting; all colors have dark mode variants.

## Requirements

- Xcode 26 or newer
- iOS 17 or newer
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (only to regenerate the project)

## Getting started

```sh
xcodegen generate   # after adding or removing files, or after changing project.yml
open FlipStats.xcodeproj
```

Select your development team under *Signing & Capabilities* before running the app on a device. The bundle identifier is `com.kittmedia.FlipStats`; change it in [project.yml](project.yml).

## Structure

| Path | Content |
| --- | --- |
| `FlipStats/Models` | SwiftData models: `Player`, `Game`, `GameParticipant` |
| `FlipStats/Statistics` | Per-player statistics and ranking |
| `FlipStats/Views` | SwiftUI screens (games, players, statistics) |
| `FlipStats/Support` | Cover color palette (light and dark), formatting and sample data |
| `FlipStatsTests` | Unit tests (Swift Testing) for scoring and statistics |
| `FlipStatsUITests` | UI tests: full flow from players to statistics, drag-and-drop order, dark mode |
| `Icon` | App icon as SVG, as a whole and split into layers |

## Tests

```sh
xcodebuild test -project FlipStats.xcodeproj -scheme FlipStats \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Launch arguments for development:

- `--uitesting`: keeps all data in memory only.
- `--sample-data`: inserts example players and games on launch.

## Crash reports

When FlipStats crashes, it sends a report to the developer the next time it starts, so the crash can be fixed. To turn that off, tap the gear on the *Spiele* tab and turn off *Absturzberichte senden*.

The reports go to `rustrak.kittmedia.com`, the developer's own server. It runs [Rustrak](https://rustrak.dev), an open source error tracker, so no third party receives them. The app creates them with the [Sentry SDK](https://github.com/getsentry/sentry-cocoa).

A report contains:

- where in the code the app crashed, and what its other threads were doing at that moment
- the error message, and the file paths of the app and the system libraries it uses
- the version of the app and when it was started
- the device model, the system version, the region setting and the memory

It contains no name, no account and no ID of you or your device. As with every connection, the server sees the IP address the report comes from. Nothing is sent unless the app crashes: no usage statistics, no network requests and no screenshots.

For development: [`CrashReporter.swift`](FlipStats/Support/CrashReporter.swift) is the same in all of the developer's apps, and [`CrashReporterDSN.swift`](FlipStats/Support/CrashReporterDSN.swift) names the Rustrak project the reports go to, one per app and platform. Debug builds report nothing, unless they get a DSN in the environment variable `CRASH_REPORTER_DSN`. Then `kill -SEGV <pid>` makes a report to try it with. Crashes aren't reported while a debugger is attached.

## Release

Everything for the App Store listing is in [AppStore/metadata.md](AppStore/metadata.md): texts, URLs, review notes, privacy and age rating answers. The privacy policy is [PRIVACY.md](PRIVACY.md).

1. Raise `CURRENT_PROJECT_VERSION` in [project.yml](project.yml) for every upload, and `MARKETING_VERSION` for every new App Store version. Run `xcodegen generate`.
2. Take the screenshots:

   ```sh
   AppStore/take-screenshots.sh
   ```

3. Archive and upload in Xcode (*Product → Archive*, then *Distribute App → App Store Connect*), or from the command line:

   ```sh
   xcodebuild archive -project FlipStats.xcodeproj -scheme FlipStats -configuration Release \
     -destination 'generic/platform=iOS' -archivePath build/FlipStats.xcarchive -allowProvisioningUpdates
   xcodebuild -exportArchive -archivePath build/FlipStats.xcarchive \
     -exportOptionsPlist AppStore/ExportOptions.plist -exportPath build/export -allowProvisioningUpdates
   ```

The export options upload the build to App Store Connect directly; the app record must exist there first.

4. Tag the version and push the tag:

   ```sh
   git tag -a v1.2.3 -m "Release notes in Markdown"
   git push origin v1.2.3
   ```

   The [release workflow](.github/workflows/release.yml) publishes a GitHub release with the tag message as its notes. A lightweight tag gets a list of commits since the previous tag instead. The tag must match `MARKETING_VERSION` in [project.yml](project.yml), or the workflow fails.

## App icon

The icon uses the colors of the Flip 7 box cover. [Icon/FlipStats-Icon.svg](Icon/FlipStats-Icon.svg) is the complete icon; it is also rendered to `FlipStats/Assets.xcassets/AppIcon.appiconset/AppIcon.png`.

For Icon Composer, use the layers in [Icon/Layers](Icon/Layers) (1024 × 1024 each):

1. `1-Background.svg`: turquoise gradient. Alternatively set the background fill in Icon Composer to a gradient from `#8FEAD6` to `#03A3C4`.
2. `2-Cards-Back.svg`: the four fanned cards
3. `3-Card-Front.svg`: the cream front card
4. `4-Seven.svg`: the "7" (coral shadow, navy outline, yellow fill)

The outlines and the "7" are SVG strokes. If Icon Composer renders them differently, convert the strokes to outlines in a vector editor first.
