# Cloudflare Cost Monitor

[Українська](README.uk.md) · [MIT License](LICENSE)

A lightweight, native macOS menu-bar utility for monitoring Cloudflare Workers AI and AI Gateway usage, keeping track of spending, and detecting unexpected activity before it becomes an expensive surprise.

Independent community project; not affiliated with or endorsed by Cloudflare.

Built with Swift, SwiftUI and AppKit. No Electron, local server, external dependencies or AI inference.

## Screenshots

| Daily activity | Model usage | Alert settings |
| :---: | :---: | :---: |
| <img src="docs/screenshots/activity.png" width="280" alt="Daily Workers AI neuron history, quota line and AI Gateway spending chart"> | <img src="docs/screenshots/usage.png" width="280" alt="Daily model usage, request and token counts"> | <img src="docs/screenshots/settings.png" width="280" alt="Configurable anomaly notifications, budgets and thresholds"> |
| Compare daily consumption against the free quota and see spending trends. | Identify the models consuming the most resources. | Customize alerts, budgets and anomaly thresholds. |

Screenshots show an example of actual account-level usage; no credentials or account identifiers are displayed.

## Features

- **Live overview:** account-wide daily Neurons usage, remaining free quota, estimated overage, Gateway spend and monthly projections.
- **Activity history:** daily charts with a quota line, expandable daily breakdowns, 7-day, current-month, 30-day and 90-day views.
- **Usage breakdown:** requests, tokens, model and Gateway usage, errors, cache hits and project attribution where metadata is available.
- **Configurable alerts:** free-quota thresholds, daily and monthly spending budgets, historical spikes, sudden jumps between polls and Gateway error rates.
- **Menu-bar integration:** quota indicator, native notifications, optional automatic panel opening and launch at login.
- **Private by design:** credentials in macOS Keychain, settings and usage history stored locally. No third-party telemetry.

## Getting started

Requires macOS 13 (Ventura) or newer and a Swift 5.9+ toolchain (Xcode or its command-line tools).

```bash
git clone https://github.com/maslybs/cloudflare-cost-monitor.git
cd cloudflare-cost-monitor
swift test
bash scripts/build.sh
open "dist/Cloudflare Cost Monitor.app"
```

Move the app to Applications if you intend to keep it installed or enable launch at login. The local build is ad-hoc signed; public distribution of prebuilt binaries requires an appropriate signing/notarization workflow. No notarized installer is currently provided.

### Connect Cloudflare

1. Open [Cloudflare API tokens](https://dash.cloudflare.com/profile/api-tokens) and create a custom token.
2. Select **Account → Account Analytics → Read**, scoped to the account you want to monitor. No write or inference permissions are needed.
3. Open the menu-bar utility and select **Settings**. Enter your Cloudflare Account ID and token.
4. Choose **Save & refresh**, then **Enable notifications** if desired.
5. Set the refresh interval (1–30 minutes), budgets and anomaly thresholds. The default is five minutes.

Never commit a token or share your local analytics snapshot. The application sends the token only to the Cloudflare analytics endpoint for authenticated requests.

## Understanding the dashboard

| Section | What it shows |
| --- | --- |
| Overview | Today's free-quota usage, estimated overage, current month and forecast |
| Activity | Daily history and expandable request/token totals |
| Usage | Today's model, Gateway and metadata-based project breakdown |
| Settings | Connection, polling, alert thresholds and startup behavior |

The app uses the existing Cloudflare GraphQL Analytics API responses to populate history, without extra history polling. Current-month data is imported when available; observed days are kept locally for up to 365 days. New snapshots replace daily totals rather than accumulating them. Dates not collected are shown as unknown, not zero.

Workers AI uses a configurable daily quota (default 10,000 Neurons) and the standard estimated overage rate of $0.011 per 1,000 Neurons. Days reset at 00:00 UTC. Gateway costs are reported estimates. **Do not blindly add Workers AI and Gateway amounts:** their coverage may overlap. Historical overage uses the current configured quota/rate; projections extrapolate month-to-date usage.

Cloudflare analytics may be delayed or sampled. This is a monitoring utility, not an invoice, hard spend limit or automatic model router. Project breakdown requires matching Gateway metadata; untagged activity is unattributed. Alerts compare reported data, and delayed batches can look like spikes. No monitoring occurs when the app is closed or the Mac is asleep; it refreshes after wake.

## Architecture

```text
Sources/
  MonitorCore/     Provider protocol, API client, models, history, anomaly rules
  MonitorApp/      Menu bar, SwiftUI views, polling, Keychain, notifications
Tests/
  MonitorCoreTests/ Offline fixtures and regression tests
Resources/         App bundle metadata
scripts/           Local build and packaging
.github/workflows/ macOS CI
```

The core is separate from platform-specific UI and storage. Additional providers can implement the `UsageProvider` protocol. Windows and Linux clients are possible future work; only macOS is currently supported and tested.

## Security and privacy

- Use a least-privilege, account-scoped read-only token.
- Tokens are stored in Keychain; preferences in UserDefaults; account-specific usage snapshots in Application Support, outside this repository.
- Disconnect removes the active account token and saved snapshot.
- API responses may contain private project labels and usage metrics. Keep local snapshots and screenshots out of public issues.
- Report suspected credential exposure privately; revoke and replace compromised tokens immediately.

## Development

Run `swift test` before submitting changes. Keep provider logic in MonitorCore, platform integrations in MonitorApp, and add regression tests for new calculations or parsing behavior. The CI workflow builds and tests on macOS.

See [Cloudflare Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/) and [AI Gateway analytics](https://developers.cloudflare.com/ai-gateway/observability/analytics/) for current provider details.

Contributions and feedback are welcome. Licensed under the [MIT License](LICENSE).
