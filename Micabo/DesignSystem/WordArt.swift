import SwiftUI

/// A small picture that hints at what a word means, so the learner does not rely on the
/// translation alone. `art` is "image:<asset>", "symbol:<SF Symbol>", "text:<short text>", "emoji:<emoji>" or "mika:<mood>".
struct WordArt: View {
    let word: Word
    var size: CGFloat = 96

    private var parts: (kind: String, name: String)? {
        guard let art = word.art, let colon = art.firstIndex(of: ":") else { return nil }
        return (String(art[..<colon]), String(art[art.index(after: colon)...]))
    }

    private var mood: MikaMood {
        switch parts?.name {
        case "happy": return .happy
        case "bravo": return .bravo
        case "wink": return .wink
        case "surprised": return .surprised
        case "thinking": return .thinking
        case "oops": return .oops
        case "sleepy": return .sleepy
        default: return .neutral
        }
    }

    var body: some View {
        if let parts {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                    .fill(parts.kind == "image" ? Color.white : Color.miBlueSoft)
                if parts.kind == "image" {
                    Image(parts.name)
                        .resizable()
                        .scaledToFit()
                        .padding(size * 0.06)
                } else if parts.kind == "text" {
                    Text(parts.name)
                        .font(.mi(size * 0.46, .black))
                        .foregroundStyle(Color.miBlue)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .padding(size * 0.08)
                } else if parts.kind == "emoji" {
                    Text(parts.name)
                        .font(.system(size: size * 0.52))
                } else if parts.kind == "mika" {
                    Mika(mood: mood, width: size * 0.7)
                } else {
                    Image(systemName: parts.name)
                        .font(.system(size: size * 0.44, weight: .bold))
                        .foregroundStyle(Color.miBlue)
                }
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
        }
    }
}
