//
//  FlarePairingView.swift
//  Flare (Native iOS) — Nearby iPhone Tap Pairing (Free Apple ID), 6-Digit Cloud Code, QR Code & Contacts
//

import SwiftUI
import UIKit
import CoreImage.CIFilterBuiltins
import AVFoundation

struct FlarePairingView: View {
    @ObservedObject var store: FlareStore
    @ObservedObject var subs: FlareSubscriptionService
    @StateObject private var nearby = FlareNearbyService.shared

    var initialPairCode: String? = nil
    let onOpenPlus: () -> Void
    let onDismiss: () -> Void

    enum PairTab: String, CaseIterable, Identifiable {
        case nearby = "Nearby"
        case code = "Code & QR"
        case contacts = "Contacts"
        var id: String { rawValue }
    }

    @State private var selectedTab: PairTab = .nearby
    @State private var myPairCode: String?
    @State private var isGeneratingCode = false
    @State private var enteredCode: String = ""
    @State private var contactPhone: String = ""
    @State private var isClaiming = false
    @State private var feedbackMessage: String?
    @State private var isError = false
    @State private var showQRScanner = false
    @State private var codePollTask: Task<Void, Never>?
    @State private var radarPulse = false

    private var theme: FlareSensoryTheme {
        store.activeTheme(isPlus: subs.isPlus)
    }

    private var atFreeLimit: Bool {
        !subs.isPlus && store.contacts.count >= FlareStore.freeContactLimit
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()

                VStack(spacing: 14) {
                    Picker("Pairing Mode", selection: $selectedTab) {
                        ForEach(PairTab.allCases) { tab in
                            Text(tab == .contacts ? "Contacts (\(store.contacts.count))" : tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 18)
                    .padding(.top, 8)

                    if let feedbackMessage {
                        Text(feedbackMessage)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(isError ? Color(hex: "#EF4444") : Color(hex: "#22C55E"))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background((isError ? Color(hex: "#EF4444") : Color(hex: "#22C55E")).opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .padding(.horizontal, 18)
                    }

                    ScrollView(showsIndicators: false) {
                        Group {
                            switch selectedTab {
                            case .nearby:
                                nearbyTabView
                            case .code:
                                codeAndQRTabView
                            case .contacts:
                                contactsTabView
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationTitle("Support Circle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(theme.accent)
                }
            }
            .onAppear {
                if let code = initialPairCode, !code.isEmpty {
                    selectedTab = .code
                    enteredCode = code
                } else {
                    nearby.startNearbyDiscovery(profile: store.profile)
                }
                radarPulse = true
            }
            .onChange(of: selectedTab) { tab in
                if tab == .nearby {
                    nearby.startNearbyDiscovery(profile: store.profile)
                } else {
                    nearby.stopNearbyDiscovery()
                }
            }
            .onDisappear {
                nearby.stopNearbyDiscovery()
                codePollTask?.cancel()
                codePollTask = nil
            }
            .sheet(isPresented: $showQRScanner) {
                FlareQRScannerSheet { scanned in
                    showQRScanner = false
                    let digits = extractPairCode(from: scanned)
                    if !digits.isEmpty {
                        enteredCode = digits
                        Task { await claimCode() }
                    } else {
                        feedbackMessage = "Could not find a 6-digit Flare code in that QR."
                        isError = true
                    }
                }
            }
        }
    }

    // MARK: - Tab 1: Nearby iPhone-to-iPhone Pairing
    private var nearbyTabView: some View {
        VStack(spacing: 18) {
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(theme.accent.opacity(0.25), lineWidth: 2)
                        .frame(width: 126, height: 126)
                        .scaleEffect(radarPulse ? 1.18 : 0.85)
                        .opacity(radarPulse ? 0.2 : 0.8)
                        .animation(.easeOut(duration: 2.0).repeatForever(autoreverses: false), value: radarPulse)

                    Circle()
                        .fill(theme.accent.opacity(0.18))
                        .frame(width: 78, height: 78)

                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }
                .padding(.top, 6)

                Text("Hold Two iPhones Near Each Other")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Open this screen on both phones. Tap a nearby person below to pair instantly via Bluetooth/Wi-Fi and auto-sync for 4G/5G alerts anywhere.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)

                if let msg = nearby.statusMessage {
                    Text(msg)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(theme.border, lineWidth: 1))

            if atFreeLimit {
                freeLimitBanner
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Nearby Flare Devices")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    if nearby.isScanning {
                        ProgressView().scaleEffect(0.8).tint(theme.accent)
                    }
                }

                if nearby.nearbyPeers.isEmpty {
                    Text("Searching nearby... Make sure Bluetooth & Local Network are enabled on both iPhones.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    ForEach(nearby.nearbyPeers) { peer in
                        HStack(spacing: 12) {
                            Text(peer.avatarEmoji)
                                .font(.system(size: 28))
                                .frame(width: 44, height: 44)
                                .background(theme.background)
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(peer.name)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.textPrimary)
                                Text(peer.role.capitalized)
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(theme.textSecondary)
                            }
                            Spacer()

                            Button {
                                if atFreeLimit {
                                    onOpenPlus()
                                } else {
                                    nearby.tapToPair(with: peer, profile: store.profile)
                                }
                            } label: {
                                Text("Tap to Pair")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(theme.accent)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.accent.opacity(0.4), lineWidth: 1.5))
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: 6-Digit Cloud Code & QR Code
    private var codeAndQRTabView: some View {
        VStack(spacing: 18) {
            if atFreeLimit {
                freeLimitBanner
            }

            // Generate My Code + QR
            VStack(spacing: 14) {
                Text("Share Your Pairing Code")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Text("Works with both the Flare iOS app and flareapp.org on any phone.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)

                if let code = myPairCode {
                    let formatted = code.count == 6 ? "\(code.prefix(3)) \(code.suffix(3))" : code
                    Text(formatted)
                        .font(.system(size: 38, weight: .heavy, design: .monospaced))
                        .foregroundStyle(theme.accent)
                        .padding(.vertical, 4)

                    if let qr = generateQRCode(from: "https://flareapp.org/#pair=\(code)") {
                        Image(uiImage: qr)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 170, height: 170)
                            .padding(12)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Text("Waiting for the other device to scan or enter this code...")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)

                    Button("Generate New Code") {
                        Task { await generateMyCode() }
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.accent)
                } else {
                    Button {
                        if atFreeLimit { onOpenPlus() }
                        else { Task { await generateMyCode() } }
                    } label: {
                        HStack(spacing: 8) {
                            if isGeneratingCode { ProgressView().tint(.white) }
                            else { Image(systemName: "qrcode") }
                            Text("Generate 6-Digit Code & QR")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(isGeneratingCode)
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(theme.border, lineWidth: 1))

            // Enter a Code or Scan QR
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Link Using Someone's Code")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    Button {
                        showQRScanner = true
                    } label: {
                        Label("Scan QR", systemImage: "qrcode.viewfinder")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.accent)
                    }
                }

                TextField("6-digit code (e.g. 482910)", text: $enteredCode)
                    .keyboardType(.numberPad)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .padding(12)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                TextField("Optional phone number (for SMS fallback)", text: $contactPhone)
                    .keyboardType(.phonePad)
                    .padding(12)
                    .background(theme.background)
                    .foregroundStyle(theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.border, lineWidth: 1))

                Button {
                    if atFreeLimit { onOpenPlus() }
                    else { Task { await claimCode() } }
                } label: {
                    HStack(spacing: 8) {
                        if isClaiming { ProgressView().tint(.white) }
                        Text("Pair Now")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#22C55E"))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .disabled(isClaiming || enteredCode.filter(\.isNumber).count < 6)
                .buttonStyle(.plain)
            }
            .padding(18)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(theme.border, lineWidth: 1))
        }
    }

    // MARK: - Tab 3: Support Circle Contacts List
    private var contactsTabView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Linked Contacts")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text(subs.isPlus ? "Unlimited (Plus)" : "\(store.contacts.count) / \(FlareStore.freeContactLimit) Free")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(atFreeLimit ? Color(hex: "#F97316") : theme.textSecondary)
            }

            if atFreeLimit {
                freeLimitBanner
            }

            if store.contacts.isEmpty {
                VStack(spacing: 10) {
                    Text("🤝").font(.system(size: 38))
                    Text("No Contacts Yet")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.textPrimary)
                    Text("Use Nearby Tap or a 6-digit Code to pair your partner, family member, or carer.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                ForEach(store.contacts) { contact in
                    HStack(spacing: 12) {
                        Text(contact.avatarEmoji)
                            .font(.system(size: 28))
                            .frame(width: 44, height: 44)
                            .background(theme.background)
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 2) {
                            Text(contact.name)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.textPrimary)
                            Text("Paired via \(contact.via)" + (contact.phone.isEmpty ? "" : " · \(contact.phone)"))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.textSecondary)
                        }
                        Spacer()

                        Button {
                            store.removeContact(id: contact.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 15))
                                .foregroundStyle(Color(hex: "#EF4444"))
                                .padding(8)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.border, lineWidth: 1))
                }
            }
        }
    }

    private var freeLimitBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .foregroundStyle(theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Free Support Circle Full (3/3)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.textPrimary)
                Text("Flare Plus unlocks unlimited family, teachers & carers.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Button("Plus") { onOpenPlus() }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(theme.accent)
                .clipShape(Capsule())
        }
        .padding(14)
        .background(theme.accent.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.accent.opacity(0.35), lineWidth: 1))
    }

    // MARK: - Actions
    private func generateMyCode() async {
        isGeneratingCode = true
        feedbackMessage = nil
        defer { isGeneratingCode = false }
        do {
            let code = try await FlareAPIService.shared.createPairCode(profile: store.profile)
            myPairCode = code
            startCodePolling(code)
        } catch {
            feedbackMessage = error.localizedDescription
            isError = true
        }
    }

    private func startCodePolling(_ code: String) {
        codePollTask?.cancel()
        codePollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                if Task.isCancelled { break }
                if let res = try? await FlareAPIService.shared.checkPairStatus(code: code),
                   res.status == "claimed",
                   let uid = res.targetUserId {
                    let contact = FlareContact(
                        id: uid,
                        targetUserId: uid,
                        name: res.targetUserName ?? "Contact",
                        role: res.targetRole ?? "contact",
                        avatarEmoji: res.targetAvatarEmoji,
                        phone: "",
                        via: "Cloud"
                    )
                    store.upsertContact(contact)
                    feedbackMessage = "🎉 Paired with \(contact.name)!"
                    isError = false
                    myPairCode = nil
                    FlareAudioService.shared.playReassurance(
                        soundEnabled: store.settings.soundEnabled,
                        hapticsEnabled: store.settings.hapticsEnabled,
                        pack: store.activeChimePack(isPlus: subs.isPlus)
                    )
                    break
                }
            }
        }
    }

    private func claimCode() async {
        isClaiming = true
        feedbackMessage = nil
        defer { isClaiming = false }
        do {
            var contact = try await FlareAPIService.shared.claimPairCode(enteredCode, profile: store.profile)
            contact.phone = contactPhone.trimmingCharacters(in: .whitespacesAndNewlines)
            store.upsertContact(contact)
            feedbackMessage = "🎉 Paired with \(contact.name)!"
            isError = false
            enteredCode = ""
            contactPhone = ""
            FlareAudioService.shared.playReassurance(
                soundEnabled: store.settings.soundEnabled,
                hapticsEnabled: store.settings.hapticsEnabled,
                pack: store.activeChimePack(isPlus: subs.isPlus)
            )
            selectedTab = .contacts
        } catch FlareAPIError.contactLimitReached(let msg) {
            feedbackMessage = msg
            isError = true
            onOpenPlus()
        } catch {
            feedbackMessage = error.localizedDescription
            isError = true
        }
    }

    private func extractPairCode(from raw: String) -> String {
        if let range = raw.range(of: #"\d{6}"#, options: .regularExpression) {
            return String(raw[range])
        }
        return ""
    }

    private func generateQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage else { return nil }
        let transformed = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgimg = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return UIImage(cgImage: cgimg)
    }
}

// MARK: - Self-Contained AVFoundation Camera QR Scanner Sheet
struct FlareQRScannerSheet: View {
    let onScan: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                FlareCameraQRRepresentable(onScan: onScan)
                    .ignoresSafeArea()

                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.9), lineWidth: 3)
                    .frame(width: 240, height: 240)
            }
            .navigationTitle("Scan Flare QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
        }
    }
}

private struct FlareCameraQRRepresentable: UIViewControllerRepresentable {
    let onScan: (String) -> Void

    func makeUIViewController(context: Context) -> FlareQRScannerViewController {
        let vc = FlareQRScannerViewController()
        vc.onScan = onScan
        return vc
    }

    func updateUIViewController(_ uiViewController: FlareQRScannerViewController, context: Context) {}
}

private final class FlareQRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onScan: ((String) -> Void)?
    private var captureSession: AVCaptureSession?
    private var hasScanned = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let session = AVCaptureSession()
        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video),
              let videoInput = try? AVCaptureDeviceInput(device: videoCaptureDevice),
              session.canAddInput(videoInput) else {
            return
        }
        session.addInput(videoInput)

        let metadataOutput = AVCaptureMetadataOutput()
        guard session.canAddOutput(metadataOutput) else { return }
        session.addOutput(metadataOutput)
        metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
        metadataOutput.metadataObjectTypes = [.qr]

        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.frame = view.layer.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)

        self.captureSession = session
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        captureSession?.stopRunning()
    }

    nonisolated func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let readable = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = readable.stringValue else { return }
        Task { @MainActor in
            guard !self.hasScanned else { return }
            self.hasScanned = true
            self.captureSession?.stopRunning()
            HapticManager.shared.success()
            self.onScan?(value)
        }
    }
}
