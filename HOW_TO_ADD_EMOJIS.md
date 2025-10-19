# How to Add More Emojis to NeuroLight

## Quick Guide

### File Location
Open: `NeuroLight/Models/EmojiOption.swift`

### Adding a New Emoji (Super Easy!)

Just add a new line in the appropriate section:

```swift
EmojiOption(emoji: "😊", label: "Your Feeling", associatedColors: [.green]),
```

### The Three Parts:

1. **emoji**: The actual emoji character (copy/paste from emoji keyboard)
2. **label**: The feeling/emotion it represents (e.g., "Happy", "Anxious", "Tired")
3. **associatedColors**: Which status color(s) it applies to:
   - `.green` - Okay/Good state
   - `.orange` - Struggling/Need support
   - `.red` - Overwhelmed/High distress
   - Can use multiple: `[.red, .orange]`

## Examples

### Add a "Sleepy" emoji for Orange (Struggling):
```swift
EmojiOption(emoji: "😴", label: "Sleepy", associatedColors: [.orange]),
```

### Add a "Proud" emoji for Green (Okay):
```swift
EmojiOption(emoji: "🦸", label: "Proud", associatedColors: [.green]),
```

### Add a "Numb" emoji for Orange and Red:
```swift
EmojiOption(emoji: "😑", label: "Numb", associatedColors: [.orange, .red]),
```

## The Sections in the File

The emoji list is organized by intensity:

1. **RED & ORANGE** - Overwhelmed & High Distress (most intense)
2. **ORANGE** - Struggling & Need Support (moderate)
3. **GREEN/ORANGE** - Managing & Neutral (between)
4. **GREEN** - Good & Positive States (doing well)

Add your emoji to the most appropriate section!

## Current Emoji Count

**Red/Orange (Overwhelmed)**: 11 emojis
**Orange (Struggling)**: 11 emojis
**Green/Orange (Managing)**: 5 emojis
**Green (Good)**: 10 emojis

**Total**: 37 emojis

## What Happens When You Add an Emoji?

1. ✅ It appears in the emoji selection grid (filtered by selected color)
2. ✅ The feeling label shows under the emoji in the grid
3. ✅ On the "Send Update" screen, it shows: Emoji + feeling name
4. ✅ Recipients see both the emoji and the feeling

## Tips

- Use clear, simple feeling words (1-2 words max)
- Make sure the emoji visually matches the feeling
- Think about which status color(s) make sense for that feeling
- Don't worry about duplicates - you can have similar feelings with different emojis!

## Example: Adding 5 New Emojis

```swift
// In the ORANGE section:
EmojiOption(emoji: "😴", label: "Sleepy", associatedColors: [.orange]),
EmojiOption(emoji: "🤐", label: "Quiet", associatedColors: [.orange]),

// In the GREEN section:
EmojiOption(emoji: "🤗", label: "Warm", associatedColors: [.green]),
EmojiOption(emoji: "😏", label: "Playful", associatedColors: [.green]),

// In the RED section:
EmojiOption(emoji: "😠", label: "Angry", associatedColors: [.red]),
```

That's it! Save the file and rebuild the app to see your new emojis.
