# NFC Setup Guide for NeuroLight

## Current Status: NFC DISABLED ✓

NFC functionality has been **disabled** to allow deployment with a **free Apple Developer account**.

## What's Been Changed:

1. **Entitlements** (`NeuroLight.entitlements`)
   - NFC entitlements are commented out
   - Can be re-enabled when using paid account

2. **NFCService.swift**
   - CoreNFC import commented out
   - `isAvailable` always returns `false`
   - All NFC methods are stubbed out
   - Full code preserved in comments

3. **LinkingMenuView.swift**
   - CoreNFC import commented out
   - NFC option only shows if `nfcService.isAvailable` (which is always false)

## Available Linking Methods (Free Account):

✅ **QR Code** - Scan or display QR codes to link users
✅ **Nearby (MultipeerConnectivity)** - Find users on the same local network
✅ **Link Code** - Enter a 6-digit code to link users
❌ **NFC** - Disabled (requires paid Apple Developer Program)

## To Re-enable NFC (Paid Account Only):

### 1. Update NeuroLight.entitlements
Uncomment the NFC entitlement:
```xml
<key>com.apple.developer.nfc.readersession.formats</key>
<array>
    <string>NDEF</string>
</array>
```

### 2. Update NFCService.swift
- Uncomment `import CoreNFC` (line 5)
- Uncomment the session variable (line 14)
- Update `checkAvailability()` to use: `isAvailable = NFCNDEFReaderSession.readingAvailable`
- Uncomment the NFC methods in `startScanning()` and `writeUserID()`
- Uncomment the entire `NFCNDEFReaderSessionDelegate` extension (lines 56-74)

### 3. Update LinkingMenuView.swift
- Uncomment `import CoreNFC` (line 3)

### 4. In Xcode
- Select your project target
- Go to "Signing & Capabilities"
- Add "Near Field Communication Tag Reading" capability
- Ensure you're signed in with a paid Apple Developer account

## Testing the App

### On Device (Free Account):
1. Connect your iPhone to your Mac
2. In Xcode, select your device as the destination
3. Build and run (Cmd+R)
4. Test the available features:
   - QR Code linking
   - Nearby users (MultipeerConnectivity)
   - Link Code
   - Traffic light status selection
   - Emoji selection
   - Reasons selection
   - Send status updates

### What to Test:
- ✅ Traffic light color selection
- ✅ Emoji grid (context-aware based on color)
- ✅ Reasons selection (accordion categories)
- ✅ QR code generation and scanning
- ✅ Nearby users discovery (requires 2 devices)
- ✅ Status history
- ✅ Settings
- ✅ Dark theme throughout

## Troubleshooting

### "Cannot find type 'StatusColor' in scope" error in Xcode:
1. Quit Xcode completely
2. Delete derived data: `rm -rf ~/Library/Developer/Xcode/DerivedData/*`
3. Reopen project in Xcode
4. Clean Build Folder: Product → Clean Build Folder (Cmd+Shift+K)
5. Build: Product → Build (Cmd+B)

### Build succeeds in terminal but fails in Xcode:
- This is an Xcode cache issue
- Follow the troubleshooting steps above

## Notes

- NFC capability requires iOS devices with NFC hardware (iPhone 7 and later)
- MultipeerConnectivity works on local networks without internet
- QR codes can be scanned using the camera permission
- All user data is stored locally using CoreData
