import Charts
import SwiftUI

struct ActivityChartView: View {
    let store: PulseStore
    @State private var hover: Date?

    private var range: (Date, Date) {
        if let day = store.previewDay {
            return (day, Calendar.current.date(byAdding: .day, value: 1, to: day)!)
        }
        return (store.now.addingTimeInterval(-2 * 3600), store.now.addingTimeInterval(22 * 3600))
    }

    private var tierGradient: LinearGradient {
        let g = HeatTier.cold.color, o = HeatTier.warm.color, r = HeatTier.hot.color
        return LinearGradient(stops: [
            .init(color: g, location: 0), .init(color: g, location: 0.395),
            .init(color: o, location: 0.395), .init(color: o, location: 0.695),
            .init(color: r, location: 0.695), .init(color: r, location: 1),
        ], startPoint: .bottom, endPoint: .top)
    }

    private var ticks: [Date] {
        let (from, to) = range
        var cal = Calendar.current
        cal.timeZone = .current
        var t = cal.dateInterval(of: .hour, for: from)!.end
        var result: [Date] = []
        while t <= to {
            if cal.component(.hour, from: t) % 4 == 0, to.timeIntervalSince(t) > 2 * 3600 { result.append(t) }
            t = cal.date(byAdding: .hour, value: 1, to: t)!
        }
        return result
    }

    var body: some View {
        let (from, to) = range
        let points = EngagementModel.series(store.platform, from: from, to: to)
        let nowScore = EngagementModel.score(store.platform, at: store.now)
        let showNow = store.now >= from && store.now <= to

        Chart {
            ForEach(points) { p in
                AreaMark(x: .value("Time", p.date), yStart: .value("Base", 0), yEnd: .value("Heat", p.score))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(tierGradient.opacity(0.18))
            }
            ForEach(points) { p in
                LineMark(x: .value("Time", p.date), y: .value("Heat", p.score))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .foregroundStyle(tierGradient)
            }
            ForEach([40, 70], id: \.self) { y in
                RuleMark(y: .value("Threshold", y))
                    .lineStyle(StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
                    .foregroundStyle(.secondary.opacity(0.6))
            }
            if showNow {
                RuleMark(x: .value("Now", store.now))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .foregroundStyle(.primary.opacity(0.5))
                    .annotation(position: .top, spacing: 2) {
                        Text("Now").font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
                    }
                PointMark(x: .value("Now", store.now), y: .value("Heat", nowScore))
                    .symbol {
                        Circle().fill(HeatTier(score: nowScore).color)
                            .frame(width: 8, height: 8)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                            .shadow(color: HeatTier(score: nowScore).color.opacity(0.8), radius: 4)
                    }
            }
            if let hover, hover >= from, hover <= to {
                let s = EngagementModel.score(store.platform, at: hover)
                RuleMark(x: .value("Hover", hover))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        callout(hover, score: s)
                    }
                PointMark(x: .value("Hover", hover), y: .value("Heat", s))
                    .foregroundStyle(HeatTier(score: s).color)
                    .symbolSize(30)
            }
        }
        .chartYScale(domain: 0...100)
        .chartXScale(domain: from...to)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 40, 70, 100]) { v in
                AxisValueLabel { Text("\(v.as(Int.self) ?? 0)").font(.system(size: 9)) }
            }
        }
        .chartXAxis {
            AxisMarks(values: ticks) { v in
                AxisGridLine().foregroundStyle(.secondary.opacity(0.15))
                AxisValueLabel {
                    if let d = v.as(Date.self) {
                        let midnight = Calendar.current.component(.hour, from: d) == 0
                        Text(midnight ? d.formatted(.dateTime.weekday(.abbreviated)) : store.time(d))
                            .font(.system(size: 9, weight: midnight ? .bold : .regular))
                    }
                }
            }
        }
        .chartXSelection(value: $hover)
        .padding(.top, 10)
        .frame(height: 160)
    }

    private func callout(_ date: Date, score: Int) -> some View {
        let tier = HeatTier(score: score)
        return VStack(alignment: .leading, spacing: 1) {
            Text("\(store.time(date, weekday: true)) \(store.shortZone(at: date))").font(.system(size: 10, weight: .semibold))
            Text("\(store.time(date, in: EngagementModel.eastern, weekday: true)) \(store.shortZone(EngagementModel.eastern, at: date))")
                .font(.system(size: 9)).foregroundStyle(.secondary)
            Text("\(score)% · \(tier.label)").font(.system(size: 10, weight: .bold)).foregroundStyle(tier.color)
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6))
    }
}
