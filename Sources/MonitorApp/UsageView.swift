import MonitorCore
import SwiftUI

struct UsageView: View {
  @ObservedObject var store: Store
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let w = store.workers {
        section(
          "Workers AI · models today", w.models.sorted { $0.metric.neurons > $1.metric.neurons },
          workers: true, project: false)
        HStack {
          metric("Input tokens", Int(w.today().input).formatted())
          Spacer()
          metric("Output tokens", Int(w.today().output).formatted())
          Spacer()
          metric("Requests", Int(w.today().requests).formatted())
        }.panel()
      }
      if let g = store.gateway {
        section(
          "Gateway · projects today", g.projects.sorted { $0.metric.cost > $1.metric.cost },
          workers: false, project: true)
        section(
          "Gateway · models today", g.models.sorted { $0.metric.cost > $1.metric.cost },
          workers: false, project: false)
        HStack {
          metric("Input tokens", Int(g.today().input).formatted())
          Spacer()
          metric("Output tokens", Int(g.today().output).formatted())
          Spacer()
          metric("Errors", Int(g.today().errors).formatted())
        }.panel()
      }
      if store.workers == nil && store.gateway == nil {
        Text("No live data yet. Connect in Settings.").foregroundStyle(.secondary)
      }
      Text(
        "Project breakdown requires Gateway metadata. Untagged requests are unattributed. Direct Workers AI traffic may not appear in Gateway."
      ).font(.caption).foregroundStyle(.secondary)
    }.padding(15)
  }
  private func section(_ title: String, _ rows: [Row], workers: Bool, project: Bool) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(title).font(.subheadline.bold())
      if rows.isEmpty { Text("No reported activity").font(.caption).foregroundStyle(.secondary) }
      ForEach(rows) { r in
        VStack(alignment: .leading, spacing: 3) {
          HStack {
            Text(
              project
                ? (r.project.isEmpty ? "Unattributed" : r.project)
                : r.model.isEmpty ? "Unknown model" : r.model
            ).font(.caption.weight(.medium)).lineLimit(2)
            Spacer()
            Text(workers ? "\(Int(r.metric.neurons)) N" : money(r.metric.cost)).font(
              .caption.monospacedDigit())
          }
          Text(
            "\(Int(r.metric.requests)) requests" + (r.gateway.isEmpty ? "" : " · " + r.gateway)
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
