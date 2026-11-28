import AppKit
import Charts
import MonitorCore
import SwiftUI

struct Dashboard: View {
  @ObservedObject var store: Store
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 10) {
        Image(systemName: "gauge").font(.system(size: 24, weight: .medium)).foregroundStyle(.blue)
        VStack(alignment: .leading) {
          Text("Cloudflare Cost Monitor").font(.headline)
          Text(store.tr("Cloudflare · account analytics")).font(.caption).foregroundStyle(
            .secondary)
        }
        Spacer()
        Button {
          store.refresh()
        } label: {
          if store.busy {
            ProgressView().controlSize(.small)
          } else {
            Image(systemName: "arrow.clockwise")
          }
        }.disabled(store.busy || !store.connected).help(store.tr("Refresh"))
        Menu {
          Link(
            store.tr("Cloudflare dashboard"),
            destination: URL(string: "https://dash.cloudflare.com/")!)
          Button(store.tr("Quit")) { NSApplication.shared.terminate(nil) }
        } label: {
          Image(systemName: "ellipsis.circle")
        }.menuStyle(.borderlessButton).fixedSize()
      }.padding(15)
      Picker("", selection: $store.tab) {
        ForEach(["Overview", "Activity", "Usage", "Settings"], id: \.self) {
          Text(store.tr($0)).font(.caption).tag($0)
        }
      }.pickerStyle(.segmented).labelsHidden().padding(.horizontal, 15).padding(.bottom, 10)
      Divider()
      ScrollView {
        if store.tab == "Settings" {
          SettingsView(store: store)
        } else if store.tab == "Activity" {
          ActivityView(store: store)
        } else if store.tab == "Usage" {
          UsageView(store: store)
        } else {
          overview
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
      Divider()
      HStack {
        Circle().fill(
          store.busy
            ? Color.blue
            : store.workerError != nil || store.gatewayError != nil
              ? Color.orange : store.connected ? Color.green : Color.gray
        ).frame(width: 7, height: 7)
        Text(
          store.busy
            ? store.tr("Refreshing…")
            : store.connected
              ? store.tr("Every {0} min", String(store.prefs.interval)) : store.tr("Not connected"))
        Spacer()
        Text(
          store.tr(
            "UTC reset · v{0}",
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
              ?? "0.4.2"))
      }.font(.caption2).foregroundStyle(.secondary).padding(10)
    }.frame(width: 450, height: 630)
      .environment(\.locale, store.language.locale)
      .environment(\.layoutDirection, store.language.rightToLeft ? .rightToLeft : .leftToRight)
  }
  private var overview: some View {
    VStack(alignment: .leading, spacing: 12) {
      if !store.connected {
        VStack(alignment: .leading, spacing: 8) {
          Text(store.tr("Connect Cloudflare")).font(.title3.bold())
          Text(store.tr("Use a read-only analytics token. No AI inference calls."))
            .foregroundStyle(.secondary)
          Button(store.tr("Connection settings")) { store.tab = "Settings" }.buttonStyle(
            .borderedProminent)
        }.panel()
      }
      ForEach(store.events) { a in
        HStack(alignment: .top) {
          Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
          VStack(alignment: .leading) {
            Text(store.tr(a.title)).font(.subheadline.bold())
            Text(store.tr(a.message, arguments: a.arguments)).font(.caption)
          }
        }.panel()
      }
      if let e = store.workerError { errorCard("Workers AI", e) }
      if let w = store.workers {
        let n = w.today().neurons
        let q = max(1, store.prefs.quota)
        VStack(alignment: .leading, spacing: 9) {
          HStack {
            Text("WORKERS AI").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Spacer()
            fresh(w)
          }
          HStack(alignment: .firstTextBaseline) {
            Text(n.formatted(.number.precision(.fractionLength(0)))).font(
              .system(size: 30, weight: .semibold, design: .rounded)
            ).monospacedDigit()
            Text("/ \(Int(q)) N").foregroundStyle(.secondary)
            Spacer()
            Text("\(Int(n/q*100))%").font(.headline)
          }
          ProgressView(value: min(1, n / q)).tint(
            n >= q ? Color.red : n / q >= store.prefs.quotaWarning / 100 ? Color.orange : Color.blue
          )
          Text(store.tr("{0} neurons remaining · resets 00:00 UTC", String(Int(max(0, q - n)))))
            .font(.caption)
            .foregroundStyle(.secondary)
          HStack {
            metric(store.tr("Today overage est."), money(max(0, n - q) * 0.000011))
            Spacer()
            metric(store.tr("Month overage est."), money(w.overage(q)))
            Spacer()
            metric(store.tr("Monthly projection"), money(w.forecast(quota: q)))
          }
          Button(store.tr("View daily activity")) { store.tab = "Activity" }.buttonStyle(.link)
          if w.truncated {
            Text(store.tr("Grouped results truncated; alerts paused.")).font(.caption)
              .foregroundStyle(
                .orange)
          }
        }.panel()
      }
      if let e = store.gatewayError { errorCard("AI Gateway", e) }
      if let g = store.gateway {
        let t = g.today()
        VStack(alignment: .leading, spacing: 9) {
          HStack {
            Text(store.tr("AI GATEWAY · ESTIMATED")).font(.caption.weight(.semibold))
              .foregroundStyle(
                .secondary)
            Spacer()
            fresh(g)
          }
          HStack {
            metric(store.tr("Today"), money(t.cost), large: true)
            Spacer()
            metric(store.tr("Month to date"), money(g.month.cost), large: true)
          }
          Divider()
          HStack {
            metric(store.tr("Monthly projection"), money(g.forecast(quota: store.prefs.quota)))
            Spacer()
            metric(store.tr("Requests today"), Int(t.requests).formatted())
            Spacer()
            metric(
              store.tr("Cache hits"), t.requests > 0 ? "\(Int(t.cached/t.requests*100))%" : "—")
          }
          if g.truncated {
            Text(store.tr("Grouped results truncated; alerts paused.")).font(.caption)
              .foregroundStyle(
                .orange)
          }
        }.panel()
        VStack(alignment: .leading, spacing: 8) {
          Text(store.tr("Gateway spend · recent UTC days")).font(.subheadline.bold())
          Chart(Array(g.daily.sorted { $0.day < $1.day }.suffix(14))) { r in
            BarMark(
              x: .value(store.tr("Day"), String(r.day.suffix(5))), y: .value("USD", r.metric.cost)
            )
            .foregroundStyle(Color.blue.gradient)
          }.frame(height: 100).chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
        }.panel()
      }
      Text(
        store.tr(
          "Analytics may be delayed or sampled. Estimates may overlap; not an invoice or hard cap.")
      ).font(.caption).foregroundStyle(.secondary)
    }.padding(15)
  }
  private func fresh(_ u: Usage) -> some View {
    Text(
      (Date().timeIntervalSince(u.fetchedAt) > Double(max(10, store.prefs.interval * 3)) * 60
        ? store.tr("STALE") + " · " : "")
        + u.fetchedAt.formatted(
          Date.FormatStyle(date: .abbreviated, time: .shortened).locale(store.language.locale))
    ).font(.caption2).foregroundStyle(.secondary)
  }
  private func errorCard(_ title: String, _ e: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(store.tr("{0} unavailable", title)).font(.subheadline.bold()).foregroundStyle(.orange)
      Text(e).font(.caption)
      Text(store.tr("Previous data is not a fresh reading.")).font(.caption2).foregroundStyle(
        .secondary)
    }.panel()
  }
}
func money(_ x: Double) -> String { String(format: x < 1 ? "$%.4f" : "$%.2f", x) }
func metric(_ label: String, _ value: String, large: Bool = false) -> some View {
  VStack(alignment: .leading, spacing: 4) {
    Text(label).font(.caption).foregroundStyle(.secondary)
    Text(value).font(large ? .title2.weight(.semibold) : .subheadline.weight(.medium))
      .monospacedDigit()
  }
}
extension View {
  func panel() -> some View {
    padding(12).frame(maxWidth: .infinity, alignment: .leading).background(
      Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 12)
    ).overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.08)))
  }
}
