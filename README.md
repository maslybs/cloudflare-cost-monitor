# Cloudflare Cost Monitor

[Українська](README.uk.md) · [Download](https://github.com/maslybs/cloudflare-cost-monitor/releases/latest) · [MIT](LICENSE)

Native macOS menu-bar utility for monitoring Cloudflare Workers AI quotas, AI Gateway costs and unusual usage. Built with Swift and SwiftUI, without third-party dependencies.

## Install

**macOS 13 Ventura or newer · Apple Silicon and Intel**

1. [Download the Universal DMG](https://github.com/maslybs/cloudflare-cost-monitor/releases/latest) from the latest release.
2. Open the DMG and drag **Cloudflare Cost Monitor** into Applications.
3. Launch the app and click its icon in the menu bar.

No Xcode or terminal required. Launch at login is enabled on first launch from Applications, subject to macOS approval. Disable it in Settings or macOS Login Items.

### First launch (Gatekeeper)

The prebuilt DMG is ad-hoc signed and **not notarized by Apple**. Only proceed if you trust this repository and have checked the download (SHA-256 checksum is provided with the release).

1. Move the app to Applications and try opening it. Dismiss the verification warning.
2. Open **System Settings → Privacy & Security** and scroll down to **Security**.
3. Click **Open Anyway** next to Cloudflare Cost Monitor (within about an hour of the first attempt).
4. Authenticate if prompted, then confirm **Open** or **Open Anyway**.

This allows only this app; do not disable Gatekeeper globally. If the Mac reports malware or damage rather than an unidentified developer, do not override that warning. See [Apple's instructions](https://support.apple.com/en-us/102445).

## Screenshots

| Activity | Usage | Settings |
| :---: | :---: | :---: |
| <img src="docs/screenshots/activity.png" width="280" alt="Daily quota and spending charts"> | <img src="docs/screenshots/usage.png" width="280" alt="Usage by model"> | <img src="docs/screenshots/settings-v0.4.1.png" width="280" alt="Alert and budget settings"> |

## Connect Cloudflare

1. Create a [custom API token](https://dash.cloudflare.com/profile/api-tokens) with **Account → Account Analytics → Read**, scoped to your account.
2. In the app's **Settings**, enter your Account ID and token, then click **Save & refresh**.
3. Enable notifications and use **Test alert** to check delivery. If no banner appears, open the notification settings from the app and check macOS Focus. Advanced thresholds are under **Advanced settings**.

## Features

- Interface in 14 languages: English, Ukrainian, French, Polish, Spanish, Italian, Simplified Chinese, Japanese, Hindi, Hebrew, Arabic, Portuguese, German and Korean. The system language is used by default when supported; otherwise English. Change it in **Settings → Language** without restarting.

- Daily Neurons quota, estimated overage and Gateway spend.
- Daily history, charts and breakdowns by model, tokens and requests.
- Configurable budgets, anomaly alerts and native notifications.
- Refresh interval from 1 to 30 minutes; local history for up to 365 days.
- Credentials in macOS Keychain; no external telemetry.

Cloudflare analytics can be delayed or sampled. Workers AI and Gateway estimates may overlap; they are not an invoice or a hard spending limit. Project attribution requires Gateway metadata.

## Build from source

Requires Swift 5.9+ and Xcode or its command-line tools.

```bash
git clone https://github.com/maslybs/cloudflare-cost-monitor.git
cd cloudflare-cost-monitor
swift test
bash scripts/build.sh --universal
open "dist/Cloudflare Cost Monitor.app"
```

Create a DMG with `bash scripts/package.sh`. See [release build instructions](docs/RELEASING.md).

[Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/) · [AI Gateway analytics](https://developers.cloudflare.com/ai-gateway/observability/analytics/)

Independent project, not affiliated with Cloudflare.
