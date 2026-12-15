import SwiftUI

/// The moods Mika, the Micabo mascot, can show. Each one is a static image in the asset catalog.
enum MikaMood: String {
    case neutral = "MikaNeutral"
    case happy = "MikaHappy"
    case bravo = "MikaBravo"
    case wink = "MikaWink"
    case surprised = "MikaSurprised"
    case thinking = "MikaThinking"
    case oops = "MikaOops"
    case sleepy = "MikaSleepy"
}

struct Mika: View {
    var mood: MikaMood = .happy
    var width: CGFloat = 190

    var body: some View {
        Image(mood.rawValue)
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .accessibilityHidden(true)
    }
}
