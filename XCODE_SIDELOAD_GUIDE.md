# Flare Native iOS — Free Apple ID Sideload & Testing Guide

Run and test the native SwiftUI **Flare** app on your real iPhone using your **MacBook Pro + Xcode** for **£0** (no £79/year Apple Developer Program subscription required).

---

## 1. Open the Project on Your MacBook Pro

1. Pull the latest changes (or copy the `NeuroLight` folder) onto your MacBook Pro.
2. Double-click **`NeuroLight.xcodeproj`** to open it in Xcode.

## 2. Sign With Your Free Apple ID (£0)

1. In the left sidebar, click the blue **NeuroLight** project icon → select the **NeuroLight** target → open the **Signing & Capabilities** tab.
2. Tick **Automatically manage signing**.
3. Under **Team**, select your personal Apple ID (`Your Name (Personal Team)`).
   - If your Apple ID isn't listed yet: open **Xcode → Settings → Accounts → + → Apple ID** and sign in.
4. If Xcode says the Bundle Identifier is already taken, change `com.p3psie.NeuroLight` to something unique (e.g. `com.yourname.flaretest`).
5. Confirm `NeuroLight.entitlements` stays clean (paid NFC/APNs entitlements are intentionally omitted so Free signing succeeds immediately).

## 3. Install & Trust on Your iPhone

1. Connect your iPhone to your MacBook Pro with a USB cable (unlock the iPhone and tap **Trust** if prompted).
2. In Xcode's top toolbar, choose your iPhone as the run destination.
3. Press **▶ Run (`Cmd + R`)**.
4. First time only on your iPhone:
   - Enable **Settings → Privacy & Security → Developer Mode** (requires a quick restart).
   - Trust your free certificate under **Settings → General → VPN & Device Management → Developer App → Trust**.
5. Launch **Flare** from your iPhone Home Screen!

> **Note on Free Apple ID expiry:** Free sideloaded builds last **7 days**. Just plug your iPhone back in and press **▶ Run** in Xcode whenever you want to refresh it for another 7 days (all your local profile, contacts, and history stay intact).

---

## 4. What Works Out of the Box on a Free Apple ID

- **Nearby iPhone-to-iPhone Tap Pairing:** Open **Contacts → Nearby** on two iPhones with Flare installed and hold them near each other. Uses `MultipeerConnectivity` (Bluetooth + Peer-to-Peer Wi-Fi) — **100% free Apple ID compatible** — and automatically pairs both phones in the Flare Cloud (`flareapp.org`) so alerts continue over 4G/5G miles apart!
- **Cross-Platform Pairing with Web PWA:** Generate a 6-digit code or scan a QR code to pair directly with anyone using `https://flareapp.org` on iPhone, Android, or Desktop.
- **2-Way Reassurance Loop & Live Carer Board:** Send a Red / Amber / Green Flare with Feelings, Contributing Factors & optional Note; receive instant 1-tap Reassurances with soft sensory chimes & haptics.
- **NFC Sticker Quick Triggers (Free Apple ID Trick!):**
  - Buy cheap NTAG215 NFC stickers (~£0.20 each).
  - Use the free **NFC Tools** App Store app to write a **URL / URI** record:
    - `flare://red` → opens Flare straight into **Overwhelmed**
    - `flare://orange` → opens Flare straight into **Struggling**
    - `flare://green` → opens Flare straight into **Stable**
    - `flare://caregiver` → opens the **Carer Board**
  - iOS natively reads NDEF URL tags in the background when you hold the top of your iPhone to the sticker — no paid CoreNFC entitlement required!

---

## 5. Testing Flare Plus & StoreKit 2 Locally (£0)

You have **two ways** to test Flare Plus locally:

1. **Instant Toggle (Fastest):** Open **Settings → Support Flare & Flare Plus** and flip the **Local Sideload Test Mode: Flare Plus** switch (automatically stripped from App Store Release builds).
2. **Real Native Apple Pay / StoreKit 2 Sheet:**
   - In Xcode, click the **NeuroLight** scheme at the top → **Edit Scheme… → Run → Options**.
   - Set **StoreKit Configuration** to **`FlareStoreKit.storekit`**.
   - Press **▶ Run**, open **Settings → Support Flare & Flare Plus**, and test purchasing **Flare Plus Monthly (£2.99)** or **Flare Plus Annual (£24.99)** with zero real charges!
