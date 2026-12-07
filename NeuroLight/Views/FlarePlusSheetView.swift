//
//  FlarePlusSheetView.swift
//  Flare (Native iOS) — Calm Support Flare & Flare Plus StoreKit 2 Sheet (Monthly & Annual)
//

import SwiftUI
import StoreKit

struct FlarePlusSheetView: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    let onDismiss: () -> Void

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        VStack(spacing: 8) {
                            Text("✨")
                                .font(.system(size: 42))
                            Text(subs.isPlus ? "Thank You for Supporting Flare" : "Support Flare & Unlock Plus")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                                .multilineTextAlignment(.center)
                            Text("Current Plan: \(subs.activePlanLabel)")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(subs.isPlus ? Color(hex: "#22C55E") : theme.accent)
                        }
                        .padding(.top, 6)

                        // Always Free Promise
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Always 100% Free & Ad-Free")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex: "#22C55E"))
                            Text("Core Traffic Light alerts, feelings & factors, Nearby iPhone pairing, up to 3 linked contacts, last 10 history records, and offline JSON export will never be paywalled.")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.textSecondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: "#22C55E").opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color(hex: "#22C55E").opacity(0.35), lineWidth: 1))

                        // What Plus Includes
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Included in Flare Plus")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)

                            plusRow("👥", "Unlimited Support Circle contacts (family, teachers & carers)")
                            plusRow("📊", "Unlimited history, Pattern & Trigger Insights + Therapist/SENCO & CSV export")
                            plusRow("🎨", "4 Sensory Themes (Soft Light, Warm Dusk, High Contrast) & 3 Gentle Chime Packs")
                            plusRow("🧩", "Custom Feelings, Contributing Factors & Saved Carer Reassurance Presets")
                            plusRow("☁️", "Encrypted Cloud Sync Key backup & Smart Home / Telegram automations")
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.border, lineWidth: 1))

                        // StoreKit 2 Plans (Monthly & Annual — NO public Lifetime)
                        VStack(spacing: 12) {
                            if !subs.products.isEmpty {
                                ForEach(subs.products, id: \.id) { product in
                                    let isAnnual = product.id == FlareSubscriptionService.annualProductID
                                    Button {
                                        Task { await subs.purchase(product) }
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 3) {
                                                HStack(spacing: 6) {
                                                    Text(product.displayName)
                                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                                    if isAnnual {
                                                        Text("SAVE 30%")
                                                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                                                            .foregroundStyle(.white)
                                                            .padding(.horizontal, 7)
                                                            .padding(.vertical, 2)
                                                            .background(Color(hex: "#22C55E"))
                                                            .clipShape(Capsule())
                                                    }
                                                }
                                                Text(product.description)
                                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                                    .foregroundStyle(theme.textSecondary)
                                                    .lineLimit(2)
                                            }
                                            Spacer()
                                            Text(product.displayPrice)
                                                .font(.system(size: 18, weight: .heavy, design: .rounded))
                                                .foregroundStyle(theme.accent)
                                        }
                                        .foregroundStyle(theme.textPrimary)
                                        .padding(16)
                                        .background(isAnnual ? theme.accent.opacity(0.14) : theme.card)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(isAnnual ? theme.accent : theme.border, lineWidth: isAnnual ? 2 : 1))
                                    }
                                    .disabled(subs.isLoading)
                                    .buttonStyle(.plain)
                                }
                            } else {
                                fallbackPlanCard(title: "Flare Plus Annual", subtitle: "Best value · Save 30%", price: "£24.99 / yr", highlight: true)
                                fallbackPlanCard(title: "Flare Plus Monthly", subtitle: "Cancel anytime", price: "£2.99 / mo", highlight: false)
                                Text("Tip: In Xcode Scheme → Run → Options, select FlareStoreKit.storekit to test full StoreKit 2 purchase sheets locally for free!")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(theme.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                        }

                        if let msg = subs.statusMessage {
                            Text(msg)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(theme.accent)
                        }

                        Button("Restore Purchases") {
                            Task { await subs.restorePurchases() }
                        }
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.textSecondary)

                        #if DEBUG
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle(isOn: $subs.debugOverridePlus) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Local Sideload Test Mode: Flare Plus")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(theme.textPrimary)
                                    Text("DEBUG build only — toggle Free vs Plus instantly without App Store Connect.")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(theme.textSecondary)
                                }
                            }
                            .tint(Color(hex: "#22C55E"))
                        }
                        .padding(14)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color(hex: "#F97316").opacity(0.6), lineWidth: 1.5))
                        #endif
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Support Flare")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .task {
                if subs.products.isEmpty {
                    await subs.loadProducts()
                }
            }
        }
    }

    private func plusRow(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(icon)
            Text(text)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(theme.textPrimary)
        }
    }

    private func fallbackPlanCard(title: String, subtitle: String, price: String, highlight: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Text(price)
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(theme.accent)
        }
        .padding(16)
        .background(highlight ? theme.accent.opacity(0.12) : theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(highlight ? theme.accent : theme.border, lineWidth: highlight ? 2 : 1))
    }
}
