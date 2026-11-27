# Cloudflare Cost Monitor

[Українська](README.uk.md) · [Download](https://github.com/maslybs/cloudflare-cost-monitor/releases/latest) · [MIT](LICENSE)

Native macOS menu-bar utility for monitoring Cloudflare Workers AI quotas, AI Gateway costs and unusual usage. Built with Swift and SwiftUI, without third-party dependencies.

## Install

**macOS 13 Ventura or newer · Apple Silicon and Intel**

1. [Download the Universal DMG](https://github.com/maslybs/cloudflare-cost-monitor/releases/latest) from the latest release.
2. Open the DMG and drag **Cloudflare Cost Monitor** into Applications.
3. Launch the app and click its icon in the menu bar.

No Xcode or terminal required. The current release is not notarized by Apple; macOS may block it on first launch. See [Apple's guidance on opening unnotarized apps](https://support.apple.com/en-us/102445).

## Screenshots

| Activity | Usage | Settings |
| :---: | :---: | :---: |
| <img src="docs/screenshots/activity.png" width="280" alt="Daily quota and spending charts"> | <img src="docs/screenshots/usage.png" width="280" alt="Usage by model"> | <img src="docs/screenshots/settings.png" width="280" alt="Alert and budget settings"> |

## Connect Cloudflare

1. Create a [custom API token](https://dash.cloudflare.com/profile/api-tokens) with **Account → Account Analytics → Read**, scoped to your account.
2. In the app's **Settings**, enter your Account ID and token, then click **Save & refresh**.
3. Enable notifications and optionally **Launch at login**.

## Features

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
