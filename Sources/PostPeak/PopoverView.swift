import ServiceManagement
import SwiftUI

struct PopoverView: View {
    @Bindable var store: PulseStore

    private var now: Date { store.now }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if store.showSettings {
                SettingsView(store: store)
            } else {
                banner
                chartSection
                platformCards
                WeekStripView(store: store)
            }
            footer
        }
        .padding(14)
        .frame(width: 360)
    }

    private var header: some View {
        let score = EngagementModel.score(store.platform, at: now)
        let tier = HeatTier(score: score)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(score)%")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(tier.color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(tier.badge)
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(tier.color.opacity(0.2), in: Capsule())
                        .foregroundStyle(tier.color)
                    Text(EngagementModel.reason(at: now))
                        .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
            }
            Picker("", selection: $store.platform) {
                ForEach(Platform.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: .infinity)
            .labelsHidden()
            HStack {
                Label("\(store.time(now, weekday: true)) \(store.zone(at: now))", systemImage: "location.fill")
                Spacer()
                Text("\(store.time(now, in: EngagementModel.eastern)) \(store.shortZone(EngagementModel.eastern, at: now))")
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 11))
            if store.platform == .all {
                let x = EngagementModel.score(.x, at: now), r = EngagementModel.score(.reddit, at: now)
                Text(x == r ? "X and Reddit are equally warm right now" : "\(x > r ? "X" : "Reddit") is hotter right now")
                    .font(.system(size: 10)).foregroundStyle(.tertiary)
            }
        }
    }

    private var banner: some View {
        let p = store.platform
        let tier = EngagementModel.tier(p, at: now)
        return VStack(alignment: .leading, spacing: 2) {
            if tier == .hot {
                if let end = EngagementModel.hotEnds(p, from: now) {
                    Text("Hot for another \(duration(end.timeIntervalSince(now)))").font(.system(size: 12, weight: .semibold))
                    Text("drops below 70% at \(store.at(end))").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            } else if let hot = EngagementModel.nextHot(p, from: now) {
                let end = EngagementModel.hotEnds(p, from: hot) ?? hot
                Text("Next Hot window in \(duration(hot.timeIntervalSince(now)))").font(.system(size: 12, weight: .semibold))
                Text("\(store.time(hot, weekday: true)) · peaks at \(EngagementModel.peak(p, from: hot, to: end))%")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                if tier == .cold, hot.timeIntervalSince(now) > 86400, let warm = EngagementModel.nextWarm(p, from: now) {
                    Text("Warm from \(store.at(warm)) (in \(duration(warm.timeIntervalSince(now))))")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(tier.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .trailing) {
            Image(systemName: tier == .hot ? "flame.fill" : "clock")
                .foregroundStyle(tier == .hot ? HeatTier.hot.color : HeatTier.hot.color.opacity(0.7))
                .padding(.trailing, 12)
        }
    }

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(store.previewDay.map { $0.formatted(.dateTime.weekday(.wide)) } ?? "Next 24 hours")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                Spacer()
                if store.previewDay != nil {
                    Button("Back to Live") { store.previewDay = nil }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(.tint.opacity(0.2), in: Capsule())
                }
            }
            ActivityChartView(store: store)
        }
    }

    private var platformCards: some View {
        HStack(spacing: 8) {
            ForEach([Platform.x, .reddit]) { p in
                let score = EngagementModel.score(p, at: now)
                let tier = HeatTier(score: score)
                let next = tier == .hot ? "Peak now" : EngagementModel.nextHot(p, from: now).map { "Hot at \(store.at($0))" } ?? "—"
                Button { store.platform = p } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Circle().fill(tier.color).frame(width: 8, height: 8)
                            Text("\(p.name) (Tech)").font(.system(size: 11, weight: .semibold))
                            Spacer()
                            Text("\(score)%").font(.system(size: 13, weight: .bold)).monospacedDigit().foregroundStyle(tier.color)
                        }
                        Text(next).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .background(.quaternary.opacity(store.platform == p ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(store.platform == p ? tier.color.opacity(0.6) : .clear))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var footer: some View {
        HStack {
            Button { store.showSettings.toggle() } label: {
                Image(systemName: store.showSettings ? "chevron.left" : "gearshape")
            }
            .buttonStyle(.borderless)
            Text("PostPeak").font(.system(size: 10, weight: .semibold)).foregroundStyle(.tertiary)
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
                .buttonStyle(.borderless)
        }
        .font(.system(size: 11))
    }
}

struct WeekStripView: View {
    let store: PulseStore

    private var days: [Date] {
        var cal = Calendar.current
        cal.firstWeekday = 2
        let start = cal.dateInterval(of: .weekOfYear, for: store.now)!.start
        return (0..<7).map { cal.date(byAdding: .day, value: $0, to: start)! }
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(days, id: \.self) { day in
                let end = Calendar.current.date(byAdding: .day, value: 1, to: day)!
                let peak = EngagementModel.peak(store.platform, from: day, to: end)
                let tier = HeatTier(score: peak)
                let isToday = Calendar.current.isDate(day, inSameDayAs: store.now)
                let selected = store.previewDay == day
                Button { store.previewDay = selected ? nil : day } label: {
                    VStack(spacing: 3) {
                        Text("\(peak)").font(.system(size: 9)).monospacedDigit().foregroundStyle(.secondary)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(tier.color.opacity(selected || isToday ? 1 : 0.75))
                            .frame(height: CGFloat(peak) * 0.4)
                        Text(day.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.system(size: 10, weight: isToday ? .bold : .regular))
                            .foregroundStyle(isToday ? .primary : .secondary)
                    }
                    .padding(.vertical, 3)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .background(selected ? Color.accentColor.opacity(0.18) : isToday ? Color.primary.opacity(0.06) : .clear,
                                in: RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 70, alignment: .bottom)
    }
}

struct SettingsView: View {
    @Bindable var store: PulseStore

    var body: some View {
        Form {
            Picker("Menu bar shows", selection: $store.menuBarMode) {
                Text("Combined (Best)").tag(Platform.all)
                Text("X").tag(Platform.x)
                Text("Reddit").tag(Platform.reddit)
            }
            Picker("Time format", selection: $store.timeFormat) {
                ForEach(TimeFormat.allCases) { Text($0.name).tag($0) }
            }
            Toggle("Launch at Login", isOn: $store.launchAtLogin)
        }
        .formStyle(.grouped)
        .frame(height: 200)
    }
}
