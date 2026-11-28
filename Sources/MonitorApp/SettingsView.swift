import MonitorCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
  @ObservedObject var store: Store
  @State private var draft = Preferences()
  @State private var token = ""
  @State private var message = ""
  @State private var showConnection = false
  @State private var showAdvanced = false
  @State private var confirmDisconnect = false

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      general
      connection
      notifications
      advanced
      HStack {
        Button(store.tr("Save & refresh")) { save() }.buttonStyle(.borderedProminent)
        Spacer()
      }
      if !message.isEmpty { hint(store.tr(message)) }
    }.padding(15).onAppear {
      draft = store.prefs
      store.refreshLaunchStatus()
      showConnection = !store.connected
      store.refreshNotificationStatus()
    }
  }
  private var general: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(store.tr("General")).font(.headline)
      Picker(store.tr("Language"), selection: $store.languagePreference) {
        Text(store.tr("System language")).tag("system")
        ForEach(AppLanguage.allCases, id: \.self) { language in
          Text(language.nativeName).tag(language.rawValue)
        }
      }.pickerStyle(.menu)
      Picker(store.tr("Refresh interval"), selection: $draft.interval) {
        ForEach([1, 2, 5, 10, 15, 30], id: \.self) {
          Text(store.tr("{0} min", String($0))).tag($0)
        }
      }
      Toggle(
        store.tr("Launch at login"),
        isOn: Binding(
          get: { store.launchStatus == .enabled },
          set: { store.setLaunchAtLogin($0) }
        ))
      if store.launchStatus == .requiresApproval {
        Button(store.tr("Allow in Login Items")) {
          SMAppService.openSystemSettingsLoginItems()
        }.buttonStyle(.link)
      }
      if !store.launchError.isEmpty { hint(store.launchError) }
    }.panel()
  }
  private var connection: some View {
    DisclosureGroup(isExpanded: $showConnection) {
      VStack(alignment: .leading, spacing: 9) {
        TextField(store.tr("32-character account ID"), text: $draft.account)
          .textFieldStyle(.roundedBorder)
        SecureField(
          store.connected
            ? store.tr("Token in Keychain · blank keeps it")
            : store.tr("Account Analytics Read API token"), text: $token
        ).textFieldStyle(.roundedBorder)
        Link(
          store.tr("Create a read-only API token ↗"),
          destination: URL(string: "https://dash.cloudflare.com/profile/api-tokens")!
        )
        .font(.caption)
        hint(store.tr("Scope the token to your account. Stored in macOS Keychain."))
        if store.connected {
          Button(store.tr("Disconnect"), role: .destructive) { confirmDisconnect = true }
            .confirmationDialog(
              store.tr("Disconnect and remove local history?"), isPresented: $confirmDisconnect
            ) {
              Button(store.tr("Disconnect"), role: .destructive) {
                store.disconnect()
                token = ""
                message = "Token removed."
              }
            }
        }
      }.padding(.top, 8)
    } label: {
      HStack {
        Text(store.tr("Cloudflare connection")).font(.headline)
        Spacer()
        Text(store.tr(store.connected ? "Connected" : "Not connected"))
          .font(.caption).foregroundStyle(store.connected ? Color.green : Color.secondary)
      }
    }.panel()
  }
  private var notifications: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(store.tr("Alerts and budgets")).font(.headline)
      Toggle(store.tr("Enable anomaly notifications"), isOn: $draft.alerts)
      number(store.tr("Warn at quota (%)"), value: $draft.quotaWarning)
      hint(store.tr("Warn before the daily free quota runs out."))
      number(store.tr("Gateway monthly budget ($)"), value: $draft.monthlyBudget)
      hint(store.tr("Notify when estimated monthly Gateway spending reaches this amount."))
      Divider()
      HStack {
        Button(store.tr("Enable notifications")) { store.requestNotifications() }
        Button(store.tr("Test alert")) { store.testNotification() }
          .buttonStyle(.borderedProminent)
      }.disabled(store.notificationBusy)
      HStack {
        Text(store.tr(store.notificationStatus)).font(.caption)
        Spacer()
        if store.notificationBusy { ProgressView().controlSize(.small) }
      }.foregroundStyle(.secondary)
      if !store.notificationResult.isEmpty { hint(store.tr(store.notificationResult)) }
      if !store.notificationDetail.isEmpty { hint(store.notificationDetail) }
      Button(store.tr("Open notification settings")) { store.openNotificationSettings() }
        .buttonStyle(.link)
    }.panel()
  }
  private var advanced: some View {
    DisclosureGroup(store.tr("Advanced settings"), isExpanded: $showAdvanced) {
      VStack(alignment: .leading, spacing: 9) {
        hint(store.tr("Defaults are suitable for most users. Change these only if needed."))
        Toggle(store.tr("Open menu panel on new alert"), isOn: $draft.autoOpen)
        number(store.tr("Daily neuron quota"), value: $draft.quota)
        number(store.tr("Gateway daily budget ($)"), value: $draft.dailyBudget)
        number(store.tr("Workers monthly overage ($)"), value: $draft.workersBudget)
        Divider()
        Text(store.tr("Anomaly sensitivity")).font(.subheadline.bold())
        hint(
          store.tr(
            "Compare daily usage with the median of previous days. Minimum values prevent alerts for tiny changes."
          ))
        number(store.tr("Spike multiplier vs. prior median"), value: $draft.spikeMultiplier)
        number(store.tr("Minimum neuron spike"), value: $draft.minNeurons)
        number(store.tr("Minimum gateway spike ($)"), value: $draft.minCost)
        hint(store.tr("Detect sudden increases between consecutive refreshes."))
        number(
          store.tr("Neuron jump per refresh (0 off)"),
          value: Binding(get: { draft.neuronBurst ?? 2000 }, set: { draft.neuronBurst = $0 }))
        number(
          store.tr("Cost jump per refresh ($, 0 off)"),
          value: Binding(get: { draft.gatewayBurst ?? 0.25 }, set: { draft.gatewayBurst = $0 }))
        number(store.tr("Gateway error rate (%)"), value: $draft.errorRate)
        number(store.tr("Minimum requests for error alert"), value: $draft.minRequests)
        hint(
          store.tr(
            "Budget 0 disables its alert. Spikes require three prior days. Alerts are deduplicated per UTC day/month."
          ))
        Divider()
        TextField(store.tr("Project metadata key"), text: $draft.projectKey).textFieldStyle(
          .roundedBorder)
        hint(
          store.tr(
            "Project attribution requires Gateway metadata. Direct Workers AI traffic may be absent."
          ))
      }.padding(.top, 8)
    }.panel()
  }
  private func hint(_ text: String) -> some View {
    Text(text).font(.caption).foregroundStyle(.secondary).fixedSize(
      horizontal: false, vertical: true)
  }
  private func number(_ label: String, value: Binding<Double>) -> some View {
    HStack {
      Text(label).font(.caption).fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 8)
      TextField("", value: value, format: .number).textFieldStyle(.roundedBorder).frame(width: 82)
    }
  }
  private func save() {
    guard draft.quota.isFinite, draft.quota > 0, draft.quotaWarning > 0, draft.quotaWarning <= 100,
      draft.spikeMultiplier >= 1, draft.dailyBudget >= 0, draft.monthlyBudget >= 0,
      draft.workersBudget >= 0, draft.minNeurons >= 0, draft.minCost >= 0, draft.errorRate > 0,
      draft.errorRate <= 100, draft.minRequests >= 1, (draft.neuronBurst ?? 2000) >= 0,
      (draft.gatewayBurst ?? 0.25) >= 0,
      [
        draft.quotaWarning, draft.spikeMultiplier, draft.dailyBudget, draft.monthlyBudget,
        draft.workersBudget, draft.minNeurons, draft.minCost, draft.errorRate, draft.minRequests,
        draft.neuronBurst ?? 2000, draft.gatewayBurst ?? 0.25,
      ].allSatisfy(\.isFinite)
    else {
      message = "Check numeric thresholds."
      return
    }
    do {
      try store.apply(draft, token)
      token = ""
      message = "Saved."
      showConnection = false
    } catch { message = store.errorText(error) }
  }
}
