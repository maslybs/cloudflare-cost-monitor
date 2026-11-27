import MonitorCore
import SwiftUI

struct UsageView: View {
  @ObservedObject var store: Store
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let w = store.workers {
        section(
          store.tr("Workers AI · models today"),
          w.models.sorted { $0.metric.neurons > $1.metric.neurons },
          workers: true, project: false)
        HStack {
          metric(store.tr("Input tokens"), Int(w.today().input).formatted())
          Spacer()
          metric(store.tr("Output tokens"), Int(w.today().output).formatted())
          Spacer()
          metric(store.tr("Requests"), Int(w.today().requests).formatted())
        }.panel()
      }
      if let g = store.gateway {
        section(
          store.tr("Gateway · projects today"),
          g.projects.sorted { $0.metric.cost > $1.metric.cost },
          workers: false, project: true)
        section(
          store.tr("Gateway · models today"), g.models.sorted { $0.metric.cost > $1.metric.cost },
          workers: false, project: false)
        HStack {
          metric(store.tr("Input tokens"), Int(g.today().input).formatted())
          Spacer()
          metric(store.tr("Output tokens"), Int(g.today().output).formatted())
          Spacer()
          metric(store.tr("Errors"), Int(g.today().errors).formatted())
        }.panel()
      }
      if store.workers == nil && store.gateway == nil {
        Text(store.tr("No live data yet. Connect in Settings.")).foregroundStyle(.secondary)
      }
      Text(
        store.tr(
          "Project attribution requires Gateway metadata. Direct Workers AI traffic may be absent.")
      ).font(.caption).foregroundStyle(.secondary)
    }.padding(15)
  }
  private func section(_ title: String, _ rows: [Row], workers: Bool, project: Bool) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(title).font(.subheadline.bold())
      if rows.isEmpty {
        Text(store.tr("No reported activity")).font(.caption).foregroundStyle(.secondary)
      }
      ForEach(rows) { r in
        VStack(alignment: .leading, spacing: 3) {
          HStack {
            Text(
              project
                ? (r.project.isEmpty ? store.tr("Unattributed") : r.project)
                : r.model.isEmpty ? store.tr("Unknown model") : r.model
            ).font(.caption.weight(.medium)).lineLimit(2)
            Spacer()
            Text(workers ? "\(Int(r.metric.neurons)) N" : money(r.metric.cost)).font(
              .caption.monospacedDigit())
          }
          Text(
            store.tr("{0} requests", String(Int(r.metric.requests)))
              + (r.gateway.isEmpty ? "" : " · " + r.gateway)
              + (r.provider.isEmpty ? "" : " · " + r.provider)
          ).font(.caption2).foregroundStyle(.secondary)
          ProgressView(
            value: min(
              1,
              (workers ? r.metric.neurons : r.metric.cost)
                / max(
                  0.000001, workers ? rows.first?.metric.neurons ?? 1 : rows.first?.metric.cost ?? 1
                ))
          ).tint(.blue)
        }
      }
    }.panel()
  }
}
