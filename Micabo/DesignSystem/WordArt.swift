import SwiftUI

/// A small picture that hints at what a word means, so the learner does not rely on the
/// translation alone. Drawn from system symbols or Mika, so it costs no extra assets.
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
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(Color.miBlueSoft)
                if parts.kind == "mika" {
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
