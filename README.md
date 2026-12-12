<p align="center"><img src="Resources/AppIcon.png" width="128" alt="PostPeak icon"></p>

# PostPeak

**[postpeak.ticekralt.com](https://postpeak.ticekralt.com)** · [Download](https://github.com/TravelingTice/PostPeak/releases/latest/download/PostPeak.zip)

A tiny native macOS menu bar app that tells you whether **right now** is a cold, warm or golden time to post tech / indie-dev content on **X** and **Reddit** — translated into whatever timezone you're currently in.

- Menu bar: colored dot + live heat %, `● 86%` (green < 40, orange 40–69, red ≥ 70)
- Popover: current score & reason, All / X / Reddit switcher, local vs US Eastern clock, next hot window countdown, interactive rolling 24h curve (hover to scrub), per-platform cards, 7-day peak strip (click a day to preview it)
- Settings: menu bar platform, time format, launch at login
- Fully offline and deterministic: hourly engagement tables anchored to `America/New_York` (DST-aware), cosine-interpolated per minute. Tweak them in [`EngagementModel.swift`](Sources/PostPeak/EngagementModel.swift).
- Reacts instantly to timezone changes, wake from sleep and day rollover.

## Build

Requires macOS 14+ and Xcode / Swift 5.9+. Zero dependencies.

```sh
./scripts/build-app.sh             # → build/PostPeak.app
cp -R build/PostPeak.app /Applications/ && open /Applications/PostPeak.app

# signed + notarized release build
SIGN_ID="Developer ID Application: …" NOTARY_PROFILE=<notarytool profile> ./scripts/build-app.sh
swift test                         # model tests (timezones, DST, interpolation, next-peak search)
```

The icon is drawn in code by `scripts/make-icon.swift` (delete `Resources/AppIcon.png` to regenerate).

The landing page lives in `site/` and deploys to Cloudflare with `cd site && npx wrangler deploy`.

Made by [Tice Kralt](https://ticekralt.com). MIT licensed.
