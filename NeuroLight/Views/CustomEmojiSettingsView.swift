//
//  CustomEmojiSettingsView.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-18.
//

import SwiftUI

struct CustomEmojiSettingsView: View {
    @StateObject private var emojiManager = CustomEmojiManager.shared
    @State private var showingAddEmoji = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                if emojiManager.customEmojis.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "face.smiling")
                            .font(.system(size: 60))
                            .foregroundColor(Theme.Colors.textSecondary)

                        Text("No Custom Emojis")
                            .font(Theme.Fonts.title())
                            .foregroundColor(Theme.Colors.text)

                        Text("Tap the + button to add your own custom emoji with feelings")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(Array(emojiManager.customEmojis.enumerated()), id: \.element.id) { index, emoji in
                                CustomEmojiRow(
                                    emoji: emoji,
                                    onDelete: {
                                        emojiManager.deleteCustomEmoji(at: index)
                                        HapticManager.shared.light()
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                }
            }
        }
        .navigationTitle("Custom Emojis")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingAddEmoji = true
                    HapticManager.shared.light()
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(Theme.Colors.green)
                }
            }
        }
        .sheet(isPresented: $showingAddEmoji) {
            AddCustomEmojiView()
        }
    }
}

struct CustomEmojiRow: View {
    let emoji: EmojiOption
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            // Emoji
            Text(emoji.emoji)
                .font(.system(size: 40))

            // Label and colors
            VStack(alignment: .leading, spacing: 6) {
                Text(emoji.label)
                    .font(Theme.Fonts.body())
                    .foregroundColor(Theme.Colors.text)

                HStack(spacing: 6) {
                    ForEach(emoji.associatedColors, id: \.self) { color in
                        Circle()
                            .fill(color.themeColor)
                            .frame(width: 16, height: 16)
                    }
                }
            }

            Spacer()

            // Delete button
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(Theme.Colors.red)
                    .frame(width: Theme.TouchTarget.minimum, height: Theme.TouchTarget.minimum)
            }
        }
        .padding(16)
        .background(Theme.Colors.cardBackground)
        .cornerRadius(12)
    }
}

struct AddCustomEmojiView: View {
    @StateObject private var emojiManager = CustomEmojiManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var emojiInput = ""
    @State private var labelInput = ""
    @State private var selectedColors: Set<StatusColor> = []
    @State private var showValidationError = false
    @State private var errorMessage = ""
    @State private var showEmojiPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Emoji Input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Emoji")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            Button {
                                showEmojiPicker = true
                                HapticManager.shared.light()
                            } label: {
                                HStack {
                                    Spacer()
                                    if emojiInput.isEmpty {
                                        Text("Tap to select emoji")
                                            .font(.system(size: 20))
                                            .foregroundColor(Theme.Colors.textSecondary)
                                    } else {
                                        Text(emojiInput)
                                            .font(.system(size: 60))
                                    }
                                    Spacer()
                                }
                                .frame(height: 80)
                                .background(Theme.Colors.cardBackground)
                                .cornerRadius(12)
                            }
                        }

                        // Label Input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Feeling/Emotion Label")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            TextField("e.g., Anxious, Happy, Tired", text: $labelInput)
                                .font(Theme.Fonts.body())
                                .padding()
                                .background(Theme.Colors.cardBackground)
                                .cornerRadius(12)
                                .autocapitalization(.words)
                        }

                        // Color Selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Associated Status Colors")
                                .font(Theme.Fonts.subtitle())
                                .foregroundColor(Theme.Colors.text)

                            Text("Select which traffic light colors this feeling applies to")
                                .font(Theme.Fonts.caption())
                                .foregroundColor(Theme.Colors.textSecondary)

                            ForEach(StatusColor.allCases, id: \.self) { color in
                                Button {
                                    if selectedColors.contains(color) {
                                        selectedColors.remove(color)
                                    } else {
                                        selectedColors.insert(color)
                                    }
                                    HapticManager.shared.light()
                                } label: {
                                    HStack {
                                        Circle()
                                            .fill(color.themeColor)
                                            .frame(width: 24, height: 24)

                                        Text(color.displayName)
                                            .font(Theme.Fonts.body())
                                            .foregroundColor(Theme.Colors.text)

                                        Spacer()

                                        if selectedColors.contains(color) {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(color.themeColor)
                                                .font(.system(size: 20))
                                        } else {
                                            Image(systemName: "circle")
                                                .foregroundColor(Theme.Colors.textSecondary)
                                                .font(.system(size: 20))
                                        }
                                    }
                                    .padding()
                                    .background(selectedColors.contains(color) ? color.themeColor.opacity(0.15) : Theme.Colors.cardBackground)
                                    .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Add Custom Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(Theme.Colors.textSecondary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveCustomEmoji()
                    }
                    .foregroundColor(Theme.Colors.green)
                    .bold()
                }
            }
            .alert("Validation Error", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .sheet(isPresented: $showEmojiPicker) {
                EmojiPickerView(selectedEmoji: $emojiInput)
            }
        }
    }

    private func saveCustomEmoji() {
        // Validation
        guard !emojiInput.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter an emoji"
            showValidationError = true
            return
        }

        guard !labelInput.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter a feeling/emotion label"
            showValidationError = true
            return
        }

        guard !selectedColors.isEmpty else {
            errorMessage = "Please select at least one status color"
            showValidationError = true
            return
        }

        // Save
        emojiManager.addCustomEmoji(
            emoji: emojiInput.trimmingCharacters(in: .whitespaces),
            label: labelInput.trimmingCharacters(in: .whitespaces),
            associatedColors: Array(selectedColors)
        )

        HapticManager.shared.success()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        CustomEmojiSettingsView()
    }
}

// Emoji Picker View
struct EmojiPickerView: View {
    @Binding var selectedEmoji: String
    @Environment(\.dismiss) private var dismiss
    @State private var emojiCategories: [(String, [String])] = []
    @State private var searchText = ""
    @State private var emojiNames: [String: [String]] = [:] // emoji -> [keywords]
    @State private var isLoading = true

    init(selectedEmoji: Binding<String>) {
        self._selectedEmoji = selectedEmoji
    }

    var filteredCategories: [(String, [String])] {
        if searchText.isEmpty {
            return emojiCategories
        }

        let lowercasedSearch = searchText.lowercased()

        // Filter emojis based on search text matching keywords
        var filtered: [(String, [String])] = []

        for (category, emojis) in emojiCategories {
            let matchingEmojis = emojis.filter { emoji in
                // Check if any keyword for this emoji matches the search
                if let keywords = emojiNames[emoji] {
                    return keywords.contains { $0.contains(lowercasedSearch) }
                }
                return false
            }

            if !matchingEmojis.isEmpty {
                filtered.append((category, matchingEmojis))
            }
        }

        return filtered
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(Theme.Colors.textSecondary)

                    TextField("Search emoji", text: $searchText)
                        .font(Theme.Fonts.body())
                        .foregroundColor(Theme.Colors.text)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                            HapticManager.shared.light()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(Theme.Colors.textSecondary)
                        }
                    }
                }
                .padding(12)
                .background(Theme.Colors.cardBackground)
                .cornerRadius(10)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Theme.Colors.background)

                if isLoading {
                    VStack(spacing: 16) {
                        Spacer()
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(Theme.Colors.green)
                        Text("Loading emojis...")
                            .font(Theme.Fonts.body())
                            .foregroundColor(Theme.Colors.textSecondary)
                        Spacer()
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            ForEach(filteredCategories, id: \.0) { category, emojis in
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(category)
                                        .font(Theme.Fonts.subtitle())
                                        .foregroundColor(Theme.Colors.text)
                                        .padding(.horizontal, 20)

                                    LazyVGrid(columns: [
                                        GridItem(.flexible()),
                                        GridItem(.flexible()),
                                        GridItem(.flexible()),
                                        GridItem(.flexible()),
                                        GridItem(.flexible()),
                                        GridItem(.flexible()),
                                        GridItem(.flexible())
                                    ], spacing: 8) {
                                        ForEach(emojis, id: \.self) { emoji in
                                            Button {
                                                selectedEmoji = emoji
                                                HapticManager.shared.success()
                                                dismiss()
                                            } label: {
                                                Text(emoji)
                                                    .font(.system(size: 36))
                                                    .frame(width: 44, height: 44)
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                        }
                        .padding(.vertical, 20)
                    }
                    .background(Theme.Colors.background)
                }
            }
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle("Select Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(Theme.Colors.textSecondary)
                }
            }
            .task {
                // Load emojis asynchronously
                await loadEmojisAsync()
            }
        }
    }

    private func loadEmojisAsync() async {
        // Load emoji names first (fast)
        loadEmojiNames()

        // Load system emojis in background
        await Task.detached(priority: .userInitiated) {
            let categories = await loadSystemEmojisInBackground()
            await MainActor.run {
                self.emojiCategories = categories
                self.isLoading = false
            }
        }.value
    }

    private func loadSystemEmojisInBackground() async -> [(String, [String])] {
        var categories: [String: [String]] = [:]

        // Scan through a wide range of Unicode to find all emojis
        // This covers most emoji ranges in Unicode
        let ranges: [ClosedRange<UInt32>] = [
            0x1F600...0x1F64F, // Emoticons
            0x1F300...0x1F5FF, // Misc Symbols and Pictographs
            0x1F680...0x1F6FF, // Transport and Map
            0x1F1E0...0x1F1FF, // Regional Indicator Symbols (flags)
            0x2600...0x26FF,   // Misc symbols
            0x2700...0x27BF,   // Dingbats
            0xFE00...0xFE0F,   // Variation Selectors
            0x1F900...0x1F9FF, // Supplemental Symbols and Pictographs
            0x1FA00...0x1FA6F, // Chess Symbols
            0x1FA70...0x1FAFF, // Symbols and Pictographs Extended-A
            0x2300...0x23FF,   // Miscellaneous Technical
            0x3030...0x303F,   // CJK Symbols
            0x3297...0x3299,   // Enclosed CJK
            0x1F000...0x1F02F, // Mahjong Tiles
            0x1F0A0...0x1F0FF, // Playing Cards
        ]

        for range in ranges {
            for codePoint in range {
                if let scalar = UnicodeScalar(codePoint) {
                    let character = String(scalar)

                    // Check if it's actually an emoji
                    if scalar.properties.isEmoji {
                        // Categorize by Unicode block
                        let category = categoryForCodePoint(codePoint)

                        if categories[category] == nil {
                            categories[category] = []
                        }
                        categories[category]?.append(character)
                    }
                }
            }
        }

        // Convert to sorted array of tuples
        return categories
            .sorted { $0.key < $1.key }
            .map { ($0.key, $0.value) }
    }

    private func categoryForCodePoint(_ codePoint: UInt32) -> String {
        switch codePoint {
        case 0x1F600...0x1F64F:
            return "Emoticons"
        case 0x1F300...0x1F5FF:
            return "Symbols & Pictographs"
        case 0x1F680...0x1F6FF:
            return "Transport & Map"
        case 0x1F1E0...0x1F1FF:
            return "Flags"
        case 0x2600...0x26FF:
            return "Miscellaneous"
        case 0x2700...0x27BF:
            return "Dingbats"
        case 0x1F900...0x1F9FF:
            return "Supplemental Symbols"
        case 0x1FA00...0x1FA6F:
            return "Extended Symbols"
        case 0x1FA70...0x1FAFF:
            return "Extended-A"
        case 0x1F000...0x1F02F:
            return "Games"
        case 0x1F0A0...0x1F0FF:
            return "Playing Cards"
        default:
            return "Other"
        }
    }

    private func loadEmojiNames() {
        // Common emoji keywords for search
        emojiNames = [
            // Faces - Positive
            "😀": ["grinning", "smile", "happy"],
            "😃": ["smile", "happy", "joy"],
            "😄": ["smile", "happy", "laugh"],
            "😁": ["grin", "happy", "teeth"],
            "😆": ["laughing", "happy", "haha"],
            "😅": ["sweat", "laugh", "relief"],
            "🤣": ["rofl", "laughing", "rolling"],
            "😂": ["tears", "joy", "crying", "laugh"],
            "🙂": ["smile", "happy", "simple"],
            "🙃": ["upside", "down", "silly"],
            "😉": ["wink", "flirt"],
            "😊": ["blush", "happy", "smile"],
            "😇": ["angel", "halo", "innocent"],
            "🥰": ["love", "hearts", "adore"],
            "😍": ["heart", "eyes", "love"],
            "🤩": ["star", "eyes", "excited"],
            "😘": ["kiss", "love", "blow"],
            "😗": ["kiss", "whistle"],
            "☺️": ["smile", "happy", "blush"],
            "😚": ["kiss", "closed", "eyes"],
            "😙": ["kiss", "smile"],
            "🥲": ["tear", "smile", "happy", "sad"],

            // Faces - Neutral/Thoughtful
            "🤔": ["thinking", "hmm", "wonder"],
            "🤨": ["eyebrow", "raised", "suspicious"],
            "😐": ["neutral", "meh", "blank"],
            "😑": ["expressionless", "blank", "meh"],
            "😶": ["no", "mouth", "silent", "quiet"],
            "🙄": ["eye", "roll", "whatever"],
            "😏": ["smirk", "smug"],
            "😒": ["unamused", "annoyed", "meh"],
            "🤐": ["zipper", "mouth", "secret", "quiet"],

            // Faces - Negative
            "😔": ["sad", "down", "pensive"],
            "😞": ["disappointed", "sad"],
            "😟": ["worried", "anxious"],
            "😕": ["confused", "unsure"],
            "🙁": ["frown", "sad"],
            "☹️": ["frown", "sad", "unhappy"],
            "😣": ["persevere", "struggle"],
            "😖": ["confounded", "frustrated"],
            "😫": ["tired", "exhausted", "fed up"],
            "😩": ["weary", "tired", "sad"],
            "🥺": ["pleading", "puppy", "eyes", "beg"],
            "😢": ["cry", "sad", "tear"],
            "😭": ["crying", "sob", "tears"],
            "😤": ["triumph", "frustrated", "mad"],
            "😠": ["angry", "mad", "grumpy"],
            "😡": ["rage", "angry", "furious"],
            "🤬": ["swearing", "cursing", "symbols"],
            "🤯": ["mind", "blown", "exploding"],
            "😳": ["flushed", "embarrassed", "shocked"],
            "🥵": ["hot", "heat", "sweating"],
            "🥶": ["cold", "freezing", "ice"],
            "😱": ["scream", "shocked", "scared"],
            "😨": ["fear", "scared", "anxious"],
            "😰": ["anxious", "nervous", "sweat"],
            "😥": ["sad", "relieved", "sweat"],
            "😓": ["sweat", "stressed", "downcast"],

            // Faces - Sick/Tired
            "🤗": ["hug", "hugging", "care"],
            "🤭": ["oops", "giggle", "hand", "mouth"],
            "🤫": ["shh", "quiet", "secret"],
            "🤥": ["lying", "pinocchio", "nose"],
            "😬": ["grimace", "awkward", "oops"],
            "😯": ["surprised", "shocked", "wow"],
            "😦": ["frown", "open", "mouth"],
            "😧": ["anguished", "distressed"],
            "😮": ["surprised", "oh", "wow"],
            "😲": ["astonished", "shocked", "gasp"],
            "🥱": ["yawn", "tired", "bored"],
            "😴": ["sleep", "zzz", "tired"],
            "🤤": ["drool", "sleep", "hungry"],
            "😪": ["sleepy", "tired", "sad"],
            "😵": ["dizzy", "confused", "knocked"],
            "🤢": ["sick", "nauseous", "ill"],
            "🤮": ["vomit", "puke", "sick"],
            "🤧": ["sneeze", "sick", "tissue"],
            "😷": ["mask", "sick", "doctor"],
            "🤒": ["thermometer", "sick", "fever"],
            "🤕": ["injured", "bandage", "hurt"],

            // Hearts
            "❤️": ["heart", "love", "red"],
            "🧡": ["orange", "heart", "love"],
            "💛": ["yellow", "heart", "love"],
            "💚": ["green", "heart", "love"],
            "💙": ["blue", "heart", "love"],
            "💜": ["purple", "heart", "love"],
            "🖤": ["black", "heart", "love"],
            "🤍": ["white", "heart", "love"],
            "🤎": ["brown", "heart", "love"],
            "💔": ["broken", "heart", "sad"],
            "❣️": ["heart", "exclamation", "love"],
            "💕": ["two", "hearts", "love"],
            "💞": ["revolving", "hearts", "love"],
            "💓": ["beating", "heart", "love"],
            "💗": ["growing", "heart", "love"],
            "💖": ["sparkling", "heart", "love"],
            "💘": ["arrow", "heart", "cupid", "love"],
            "💝": ["gift", "heart", "love"],

            // Hands
            "👍": ["thumbs", "up", "yes", "good"],
            "👎": ["thumbs", "down", "no", "bad"],
            "👊": ["fist", "bump", "punch"],
            "✊": ["fist", "raised", "power"],
            "🤛": ["fist", "left", "bump"],
            "🤜": ["fist", "right", "bump"],
            "🤞": ["fingers", "crossed", "luck", "hope"],
            "✌️": ["peace", "victory", "two"],
            "🤟": ["love", "you", "hand"],
            "🤘": ["rock", "metal", "horns"],
            "👌": ["ok", "okay", "perfect"],
            "🤌": ["pinched", "fingers", "italian"],
            "🤏": ["pinching", "small", "little"],
            "👈": ["left", "point", "finger"],
            "👉": ["right", "point", "finger"],
            "👆": ["up", "point", "finger"],
            "👇": ["down", "point", "finger"],
            "☝️": ["index", "point", "up", "one"],
            "✋": ["hand", "raised", "stop"],
            "🤚": ["raised", "back", "hand"],
            "🖐": ["hand", "fingers", "splayed"],
            "🖖": ["vulcan", "spock", "star", "trek"],
            "👋": ["wave", "hello", "goodbye"],
            "🤙": ["call", "me", "shaka"],
            "💪": ["muscle", "strong", "flex", "arm"],
            "🙏": ["pray", "please", "thanks", "hope"],

            // Common symbols
            "⭐": ["star", "favorite"],
            "✨": ["sparkle", "stars", "shine"],
            "🔥": ["fire", "hot", "lit"],
            "💯": ["hundred", "perfect", "100"],
            "💥": ["boom", "explosion", "bang"],
            "💫": ["dizzy", "stars"],
            "💦": ["sweat", "water", "droplets"],
            "💨": ["dash", "wind", "fast"],

            // Activities
            "⚽": ["soccer", "ball", "football"],
            "🏀": ["basketball", "ball"],
            "🏈": ["football", "american"],
            "⚾": ["baseball", "ball"],
            "🎾": ["tennis", "ball"],
            "🏐": ["volleyball", "ball"],
            "🎱": ["billiards", "pool", "8ball"],
            "🎮": ["game", "controller", "video"],
            "🎯": ["target", "bullseye", "dart"],
            "🎲": ["dice", "game"],
            "🎸": ["guitar", "music", "rock"],
            "🎹": ["piano", "keyboard", "music"],
            "🎤": ["microphone", "sing", "music"],
            "🎧": ["headphone", "music"],
            "🎬": ["clapper", "movie", "film"],
            "🎨": ["art", "palette", "paint"],
            "🎭": ["theater", "drama", "masks"],
        ]
    }
}
