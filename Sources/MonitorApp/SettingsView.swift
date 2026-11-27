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
      Picker(store.tr("Language"), selection: $store.language) {
        ForEach(AppLanguage.allCases, id: \.self) { language in
          Text(language.nativeName).tag(language)
        }
      }.pickerStyle(.menu).panel()
      VStack(alignment: .leading, spacing: 9) {
        Text(store.tr("Cloudflare connection")).font(.headline)
        TextField(store.tr("32-character account ID"), text: $draft.account).textFieldStyle(
          .roundedBorder)
        SecureField(
          store.connected
            ? store.tr("Token in Keychain · blank keeps it")
            : store.tr("Account Analytics Read API token"),
          text: $token
        ).textFieldStyle(.roundedBorder)
        Link(
          store.tr("Create a read-only API token ↗"),
          destination: URL(string: "https://dash.cloudflare.com/profile/api-tokens")!
        ).font(.caption)
        Text(
          store.tr("Scope the token to your account. Stored in macOS Keychain.")
        ).font(.caption).foregroundStyle(.secondary)
        TextField(store.tr("Project metadata key"), text: $draft.projectKey).textFieldStyle(
          .roundedBorder)
        Picker(store.tr("Refresh interval"), selection: $draft.interval) {
          ForEach([1, 2, 5, 10, 15, 30], id: \.self) {
            Text(store.tr("{0} min", String($0))).tag($0)
          }
        }
      }.panel()
      VStack(alignment: .leading, spacing: 8) {
        Text(store.tr("Alerts and budgets")).font(.headline)
        Toggle(store.tr("Enable anomaly notifications"), isOn: $draft.alerts)
        Toggle(store.tr("Open menu panel on new alert"), isOn: $draft.autoOpen)
        number(store.tr("Daily neuron quota"), value: $draft.quota)
        number(store.tr("Warn at quota (%)"), value: $draft.quotaWarning)
        number(store.tr("Gateway daily budget ($)"), value: $draft.dailyBudget)
        number(store.tr("Gateway monthly budget ($)"), value: $draft.monthlyBudget)
        number(store.tr("Workers monthly overage ($)"), value: $draft.workersBudget)
        number(store.tr("Spike multiplier vs. prior median"), value: $draft.spikeMultiplier)
        number(store.tr("Minimum neuron spike"), value: $draft.minNeurons)
        number(store.tr("Minimum gateway spike ($)"), value: $draft.minCost)
        number(
          store.tr("Neuron jump per refresh (0 off)"),
          value: Binding(get: { draft.neuronBurst ?? 2000 }, set: { draft.neuronBurst = $0 }))
        number(
          store.tr("Cost jump per refresh ($, 0 off)"),
          value: Binding(get: { draft.gatewayBurst ?? 0.25 }, set: { draft.gatewayBurst = $0 }))
        number(store.tr("Gateway error rate (%)"), value: $draft.errorRate)
        number(store.tr("Minimum requests for error alert"), value: $draft.minRequests)
        HStack {
          Button(store.tr("Enable notifications")) { store.requestNotifications() }
          Button(store.tr("Test alert")) { store.testNotification() }
        }
        Text(store.tr(store.notificationStatus)).font(.caption).foregroundStyle(.secondary)
        Text(
          store.tr(
            "Budget 0 disables its alert. Spikes require three prior days. Alerts are deduplicated per UTC day/month."
          )
        ).font(.caption2).foregroundStyle(.secondary)
      }.panel()
      Toggle(store.tr("Launch at login"), isOn: $launch).onChange(of: launch) { v in
        do {
          if v {
            try SMAppService.mainApp.register()
          } else {
            try SMAppService.mainApp.unregister()
          }
        } catch { message = store.errorText(error) }
      }
      HStack {
        Button(store.tr("Save & refresh")) { save() }.buttonStyle(.borderedProminent)
        Spacer()
        Button(store.tr("Disconnect"), role: .destructive) {
          store.disconnect()
          token = ""
          message = "Token removed."
        }.disabled(!store.connected)
      }
      if !message.isEmpty { Text(store.tr(message)).font(.caption).foregroundStyle(.secondary) }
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
    } catch { message = store.errorText(error) }
  }
}
