import Charts
import MonitorCore
import SwiftUI

struct ActivityView: View {
  @ObservedObject var store: Store
  @State private var period = "Month"
  @State private var selected: String?
  private var days: [ActivityDay] {
    let now = Date()
    let start =
      period == "Month"
      ? UTC.month(now)
      : UTC.calendar.date(byAdding: .day, value: -(Int(period.dropLast()) ?? 30) + 1, to: now)!
    return store.history.days(from: start, through: now)
  }
  var body: some View {
    let rows = days
    let quota = store.prefs.quota
    let known = rows.compactMap(\.workers)
    let over = known.filter { $0.neurons > quota }.count
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("Daily activity").font(.title3.bold())
        Spacer()
        Text("UTC").font(.caption).foregroundStyle(.secondary)
      }
      Picker("Period", selection: $period) {
        ForEach(["7d", "Month", "30d", "90d"], id: \.self) { Text($0) }
      }.pickerStyle(.segmented).labelsHidden()
      if store.workerError != nil || store.gatewayError != nil {
        Label(
          "One or more sources failed to refresh. Showing last reported values.",
          systemImage: "exclamationmark.circle"
        ).font(.caption).foregroundStyle(.orange)
      }
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Text("Workers AI · Neurons").font(.subheadline.bold())
          Spacer()
          Text("\(over) / \(known.count) days over quota").font(.caption).foregroundStyle(
            .secondary)
        }
        if known.isEmpty {
          Text("No reported usage for this period.").font(.caption).foregroundStyle(.secondary)
        } else {
          Chart {
            ForEach(rows) { row in
              if let w = row.workers {
                BarMark(x: .value("UTC day", row.day), y: .value("Neurons", w.neurons))
                  .foregroundStyle(w.neurons > quota ? Color.orange : Color.blue)
              }
            }
            RuleMark(y: .value("Daily quota", quota))
              .foregroundStyle(Color.orange).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
          }
          .chartXScale(domain: rows.map(\.day))
          .chartXAxis {
            AxisMarks(
              values: rows.enumerated().filter { $0.offset % max(1, rows.count / 5) == 0 }.map {
                $0.element.day
              }
            ) { value in
              AxisGridLine()
              AxisValueLabel { if let day = value.as(String.self) { Text(String(day.suffix(5))) } }
            }
          }
          .frame(height: 138)
          HStack(spacing: 12) {
            legend(.blue, "Within quota")
            legend(.orange, "Over quota")
            Spacer()
            Text("Limit \(Int(quota).formatted())").font(.caption2).foregroundStyle(.secondary)
          }
        }
        HStack {
          metric(
            "Estimated overage", money(rows.compactMap { $0.overage(quota: quota) }.reduce(0, +)))
          Spacer()
          metric("Neurons total", Int(known.reduce(0) { $0 + $1.neurons }).formatted())
        }
      }.panel()
      VStack(alignment: .leading, spacing: 8) {
        Text("AI Gateway · estimated spend").font(.subheadline.bold())
        if rows.allSatisfy({ $0.gateway == nil }) {
          Text("No reported usage for this period.").font(.caption).foregroundStyle(.secondary)
        } else {
          Chart {
            ForEach(rows) { row in
              if let g = row.gateway {
                BarMark(x: .value("UTC day", row.day), y: .value("USD", g.cost))
                  .foregroundStyle(Color.teal)
              }
            }
          }.chartXScale(domain: rows.map(\.day))
            .chartXAxis {
              AxisMarks(
                values: rows.enumerated().filter { $0.offset % max(1, rows.count / 5) == 0 }.map {
                  $0.element.day
                }
              ) { value in
                AxisValueLabel {
                  if let day = value.as(String.self) { Text(String(day.suffix(5))) }
                }
              }
            }.frame(height: 110)
          HStack {
            metric("Period spend", money(rows.compactMap(\.gateway).reduce(0) { $0 + $1.cost }))
            Spacer()
            metric(
              "Requests", Int(rows.compactMap(\.gateway).reduce(0) { $0 + $1.requests }).formatted()
            )
          }
        }
      }.panel()
      VStack(alignment: .leading, spacing: 7) {
        Text("Day-by-day breakdown").font(.subheadline.bold())
        HStack {
          Text("UTC date").frame(maxWidth: .infinity, alignment: .leading)
          Text("Neurons").frame(width: 77, alignment: .trailing)
          Text("Overage").frame(width: 77, alignment: .trailing)
          Text("Gateway").frame(width: 77, alignment: .trailing)
          Image(systemName: "chevron.down").opacity(0)
        }.font(.caption2.weight(.medium)).foregroundStyle(.secondary)
        ForEach(Array(rows.reversed())) { row in
          Button {
            selected = selected == row.id ? nil : row.id
          } label: {
            HStack {
              VStack(alignment: .leading, spacing: 2) {
                Text(row.day).font(.caption.monospacedDigit())
                if row.day == UTC.day(Date()) {
                  Text("Today · partial").font(.caption2).foregroundStyle(.secondary)
                }
              }.frame(maxWidth: .infinity, alignment: .leading)
              Text(row.workers.map { Int($0.neurons).formatted() } ?? "—")
                .foregroundStyle((row.workers?.neurons ?? 0) > quota ? Color.orange : Color.primary)
                .frame(width: 77, alignment: .trailing)
              Text(row.overage(quota: quota).map(money) ?? "—").frame(
                width: 77, alignment: .trailing)
              Text(row.gateway.map { money($0.cost) } ?? "—").frame(width: 77, alignment: .trailing)
              Image(systemName: selected == row.id ? "chevron.up" : "chevron.down").font(.caption2)
                .foregroundStyle(.secondary)
            }.font(.caption.monospacedDigit()).contentShape(Rectangle())
          }.buttonStyle(.plain)
          if selected == row.id {
            if let w = row.workers { detail("Workers AI", w) }
            if let g = row.gateway { detail("Gateway", g) }
            if !row.reported {
              Text("No data reported or collected for this day.").font(.caption).foregroundStyle(
                .secondary)
            }
          }
          Divider()
        }
      }.panel()
      Text(
        "History is imported from the current UTC month and retained locally for up to 365 days as the app runs. Earlier days not collected are shown as —, not zero. Costs are separate estimates; sources may overlap. Historical overage uses the current configured quota."
      ).font(.caption).foregroundStyle(.secondary)
    }.padding(15)
  }
  private func legend(_ color: Color, _ name: String) -> some View {
    HStack(spacing: 4) {
      Circle().fill(color).frame(width: 7, height: 7)
      Text(name).font(.caption2).foregroundStyle(.secondary)
    }
  }
  private func detail(_ name: String, _ m: Metric) -> some View {
    VStack(alignment: .leading, spacing: 5) {
      Text(name).font(.caption.bold())
      HStack {
        metric("Requests", Int(m.requests).formatted())
        Spacer()
        metric("Input tokens", Int(m.input).formatted())
        Spacer()
        metric("Output tokens", Int(m.output).formatted())
      }
    }.padding(8).background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 6))
  }
}
