//
//  FlareHistoryInsightsView.swift
//  Flare (Native iOS) — History Log, Pattern & Trigger Insights, Therapist/SENCO & CSV ShareLink Export
//

import SwiftUI

struct FlareHistoryInsightsView: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onOpenPlus: () -> Void
    let onDismiss: () -> Void

    @State private var direction: Int = 0 // 0 = Sent, 1 = Received
    @State private var colorFilter: FlareColor? = nil
    @State private var showClearConfirm = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var rawList: [FlareRecord] {
        direction == 0 ? store.sentHistory : store.receivedHistory
    }

    private var filteredList: [FlareRecord] {
        let base = colorFilter == nil ? rawList : rawList.filter { $0.color == colorFilter }
        if subs.isPlus { return base }
        return Array(base.prefix(FlareStore.freeHistoryLimit))
    }

    private var hiddenCount: Int {
        let total = colorFilter == nil ? rawList.count : rawList.filter { $0.color == colorFilter }.count
        return subs.isPlus ? 0 : max(0, total - FlareStore.freeHistoryLimit)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Picker("Direction", selection: $direction) {
                            Text("Sent (\(store.sentHistory.count))").tag(0)
                            Text("Received (\(store.receivedHistory.count))").tag(1)
                        }
                        .pickerStyle(.segmented)

                        insightsCard

                        // Color Filter Pills
                        HStack(spacing: 8) {
                            filterPill(title: "All", color: nil)
                            ForEach(FlareColor.allCases) { c in
                                filterPill(title: "\(c.emoji) \(c.displayName)", color: c)
                            }
                        }

                        if filteredList.isEmpty {
                            VStack(spacing: 10) {
                                Text("📘").font(.system(size: 38))
                                Text("No Check-Ins Yet")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                Text("Your sent and received Flares will appear here privately on your device.")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(theme.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(24)
                            .frame(maxWidth: .infinity)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        } else {
                            ForEach(filteredList) { item in
                                historyRowCard(item)
                            }
                        }

                        if hiddenCount > 0 {
                            Button {
                                onOpenPlus()
                            } label: {
                                VStack(spacing: 4) {
                                    Text("+ \(hiddenCount) older check-in(s) stored safely")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(theme.textPrimary)
                                    Text("Unlock unlimited history & Therapist Export with Flare Plus")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(theme.accent)
                                }
                                .padding(16)
                                .frame(maxWidth: .infinity)
                                .background(theme.accent.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.accent.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("History & Insights")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !rawList.isEmpty {
                        Button("Clear") { showClearConfirm = true }
                            .foregroundStyle(Color(hex: "#EF4444"))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .alert("Clear \(direction == 0 ? "Sent" : "Received") History?", isPresented: $showClearConfirm) {
                Button("Clear", role: .destructive) {
                    if direction == 0 { store.clearSentHistory() }
                    else { store.clearReceivedHistory() }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var insightsCard: some View {
        let dirLabel = direction == 0 ? "Sent" : "Received"
        if subs.isPlus {
            let ins = store.computeInsights(for: rawList)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Pattern & Trigger Insights", systemImage: "sparkles")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    Text("Peak: \(ins.peakTime)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }

                HStack(spacing: 10) {
                    statBadge(label: "🔴 Red", value: "\(ins.redCount)", tint: FlareColor.red.tint)
                    statBadge(label: "🟠 Amber", value: "\(ins.orangeCount)", tint: FlareColor.orange.tint)
                    statBadge(label: "🟢 Green", value: "\(ins.greenCount)", tint: FlareColor.green.tint)
                }

                if !ins.topFactors.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Top Contributing Factors")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textSecondary)
                        Text(ins.topFactors.map { "\($0.0) (\($0.1)×)" }.joined(separator: "  ·  "))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                    }
                }

                if !ins.topHelpSuggestions.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Most Requested Support")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textSecondary)
                        Text(ins.topHelpSuggestions.map { "\($0.0) (\($0.1)×)" }.joined(separator: "  ·  "))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                    }
                }

                if !ins.topFeelings.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Most Frequent Feelings")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textSecondary)
                        Text(ins.topFeelings.map { "\($0.0) (\($0.1)×)" }.joined(separator: "  ·  "))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                    }
                }

                if !rawList.isEmpty {
                    HStack(spacing: 10) {
                        ShareLink(
                            item: store.buildTherapistSummary(for: rawList, direction: dirLabel),
                            subject: Text("Flare Pattern & Check-in Report")
                        ) {
                            Label("Therapist Report", systemImage: "doc.text.fill")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(theme.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        ShareLink(
                            item: store.buildCSV(for: rawList, direction: dirLabel),
                            subject: Text("Flare Check-in Log (CSV)")
                        ) {
                            Label("Export CSV", systemImage: "tablecells")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(theme.background)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))
                        }
                    }
                }
            }
            .padding(16)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.accent.opacity(0.4), lineWidth: 1.5))
        } else {
            Button {
                onOpenPlus()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 22))
                        .foregroundStyle(theme.accent)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Pattern Insights & Therapist Export")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.textPrimary)
                        Text("Spot recurring sensory triggers, peak times of day & export SENCO/therapist reports in Flare Plus.")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(16)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    private func statBadge(label: String, value: String, tint: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(tint)
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(tint.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func filterPill(title: String, color: FlareColor?) -> some View {
        let active = colorFilter == color
        return Button {
            colorFilter = color
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(active ? .white : theme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(active ? (color?.tint ?? theme.accent) : theme.card)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.border, lineWidth: active ? 0 : 1))
        }
        .buttonStyle(.plain)
    }

    private func historyRowCard(_ item: FlareRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(item.color.tint).frame(width: 10, height: 10)
                    Text(direction == 0 ? item.color.displayName : "\(item.userName) · \(item.color.displayName)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                }
                Spacer()
                Text(item.parsedDate.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
            }

            if !item.feelings.isEmpty {
                Text(item.feelings.map { "\($0.emoji) \($0.label)" }.joined(separator: "  ·  "))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
            }

            if !item.factors.isEmpty {
                Text("Factors: " + item.factors.map(\.text).joined(separator: ", "))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
            }

            if !item.helpSuggestions.isEmpty {
                Text("What helps: " + item.helpSuggestions.map { "\($0.icon) \($0.text)" }.joined(separator: " · "))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(item.color.tint)
            }

            if let msg = item.message, !msg.isEmpty {
                Text("\"\(msg)\"")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .italic()
                    .foregroundStyle(theme.textPrimary)
            }

            if !item.reassurances.isEmpty {
                Divider().background(theme.border)
                ForEach(item.reassurances) { r in
                    Text("❤️ \(r.caregiverName): \(r.message)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(item.color.tint.opacity(0.35), lineWidth: 1))
    }
}
