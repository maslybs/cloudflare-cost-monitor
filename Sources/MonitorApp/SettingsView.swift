import MonitorCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
  @ObservedObject var store: Store
  @State var draft = Preferences()
  @State var token = ""
  @State var message = ""
  @State var launch = false
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 9) {
        Text("Cloudflare connection").font(.headline)
        TextField("32-character account ID", text: $draft.account).textFieldStyle(.roundedBorder)
        SecureField(
          store.connected
            ? "Token in Keychain · blank keeps it" : "Account Analytics Read API token",
          text: $token
        ).textFieldStyle(.roundedBorder)
        Link(
          "Create a read-only API token ↗",
          destination: URL(string: "https://dash.cloudflare.com/profile/api-tokens")!
        ).font(.caption)
        Text(
          "Scope the token to your account. The token is stored in macOS Keychain, never in source code."
        ).font(.caption).foregroundStyle(.secondary)
        TextField("Project metadata key", text: $draft.projectKey).textFieldStyle(.roundedBorder)
        Picker("Refresh interval", selection: $draft.interval) {
          ForEach([1, 2, 5, 10, 15, 30], id: \.self) { Text("\($0) min").tag($0) }
        }
      }.panel()
      VStack(alignment: .leading, spacing: 8) {
        Text("Alerts and budgets").font(.headline)
        Toggle("Enable anomaly notifications", isOn: $draft.alerts)
        Toggle("Open menu panel on new alert", isOn: $draft.autoOpen)
        number("Daily neuron quota", value: $draft.quota)
        number("Warn at quota (%)", value: $draft.quotaWarning)
        number("Gateway daily budget ($)", value: $draft.dailyBudget)
        number("Gateway monthly budget ($)", value: $draft.monthlyBudget)
        number("Workers monthly overage ($)", value: $draft.workersBudget)
        number("Spike multiplier vs. prior median", value: $draft.spikeMultiplier)
        number("Minimum neuron spike", value: $draft.minNeurons)
        number("Minimum gateway spike ($)", value: $draft.minCost)
        number(
          "Neuron jump per refresh (0 off)",
          value: Binding(get: { draft.neuronBurst ?? 2000 }, set: { draft.neuronBurst = $0 }))
        number(
          "Cost jump per refresh ($, 0 off)",
          value: Binding(get: { draft.gatewayBurst ?? 0.25 }, set: { draft.gatewayBurst = $0 }))
        number("Gateway error rate (%)", value: $draft.errorRate)
        number("Minimum requests for error alert", value: $draft.minRequests)
        HStack {
          Button("Enable notifications") { store.requestNotifications() }
          Button("Test alert") { store.testNotification() }
        }
        Text(store.notificationStatus).font(.caption).foregroundStyle(.secondary)
        Text(
          "Budget 0 disables its alert. Spike detection requires at least three prior reported days. Alerts are deduplicated per UTC day/month."
        ).font(.caption2).foregroundStyle(.secondary)
      }.panel()
      Toggle("Launch at login", isOn: $launch).onChange(of: launch) { v in
        do {
          if v {
            try SMAppService.mainApp.register()
          } else {
            try SMAppService.mainApp.unregister()
          }
        } catch { message = error.localizedDescription }
      }
      HStack {
        Button("Save & refresh") { save() }.buttonStyle(.borderedProminent)
        Spacer()
        Button("Disconnect", role: .destructive) {
          store.disconnect()
          token = ""
          message = "Token removed."
        }.disabled(!store.connected)
      }
      if !message.isEmpty { Text(message).font(.caption).foregroundStyle(.secondary) }
    }.padding(15).onAppear {
      draft = store.prefs
      launch = SMAppService.mainApp.status == .enabled
    }
  }
  private func number(_ label: String, value: Binding<Double>) -> some View {
    HStack {
      Text(label).font(.caption)
      Spacer()
      TextField("", value: value, format: .number).textFieldStyle(.roundedBorder).frame(width: 82)
    }
  }
  private func save() {
    guard draft.quota > 0, draft.quotaWarning > 0, draft.quotaWarning <= 100,
      draft.spikeMultiplier >= 1, draft.dailyBudget >= 0, draft.monthlyBudget >= 0,
      draft.workersBudget >= 0, draft.minNeurons >= 0, draft.minCost >= 0, draft.errorRate > 0,
      draft.errorRate <= 100, draft.minRequests >= 1
    else {
      message = "Check numeric thresholds."
      return
    }
    do {
      try store.apply(draft, token)
      token = ""
      message = "Saved."
      store.tab = "Overview"
    } catch { message = error.localizedDescription }
  }
}
