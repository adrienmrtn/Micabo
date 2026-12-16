import SwiftUI

/// Alternating rays around a centre, used behind the hero of the end screens.
struct Sunburst: Shape {
    var rays: Int = 12

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = max(rect.width, rect.height) / 2
        let step = 2 * Double.pi / Double(max(rays, 1))
        for index in 0..<max(rays, 1) {
            let start = Double(index) * step
            let end = start + step / 2
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x + CGFloat(cos(start)) * radius, y: center.y + CGFloat(sin(start)) * radius))
            path.addLine(to: CGPoint(x: center.x + CGFloat(cos(end)) * radius, y: center.y + CGFloat(sin(end)) * radius))
            path.closeSubpath()
        }
        return path
    }
}

/// The coloured top of an end screen: turning rays, confetti, a bobbing mascot, stars and the headline.
struct CelebrationHero<Centre: View>: View {
    let top: Color
    let bottom: Color
    var foreground: Color
    var rays: Color
    var festive: Bool
    var stars: Int?
    let title: String
    var hanzi: String?
    var subtitle: String?
    let centre: Centre

    @State private var spin = false
    @State private var bob = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        top: Color,
        bottom: Color,
        foreground: Color = .white,
        rays: Color = Color.white.opacity(0.12),
        festive: Bool = true,
        stars: Int? = nil,
        title: String,
        hanzi: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder centre: () -> Centre
    ) {
        self.top = top
        self.bottom = bottom
        self.foreground = foreground
        self.rays = rays
        self.festive = festive
        self.stars = stars
        self.title = title
        self.hanzi = hanzi
        self.subtitle = subtitle
        self.centre = centre()
    }

    /// Three stars for nine answers in ten, two for six in ten, one otherwise.
    static func stars(correct: Int, total: Int) -> Int {
        guard total > 0 else { return 3 }
        let percent = correct * 100 / total
        if percent >= 90 { return 3 }
        return percent >= 60 ? 2 : 1
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if festive {
                    Circle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 184, height: 184)
                    sparkle(size: 22, x: -112, y: -52, delay: 0.30)
                    sparkle(size: 14, x: -88, y: 44, delay: 0.45)
                    sparkle(size: 18, x: 108, y: -64, delay: 0.38)
                    sparkle(size: 12, x: 118, y: 30, delay: 0.52)
                }
                centre
                    .offset(y: bob ? -5 : 4)
            }
            .frame(height: 188)

            if let stars {
                starRow(stars)
                    .padding(.top, 8)
            }

            Text(title)
                .font(.mi(30, .black))
                .foregroundStyle(foreground)
                .multilineTextAlignment(.center)
                .padding(.top, 10)
                .appearUp(delay: 0.2)
            if let hanzi {
                Text(hanzi)
                    .font(.hanzi(19))
                    .foregroundStyle(foreground)
                    .padding(.top, 4)
                    .appearUp(delay: 0.26)
            }
            if let subtitle {
                Text(subtitle)
                    .font(.mi(14, .bold))
                    .foregroundStyle(foreground.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.top, 3)
                    .appearUp(delay: 0.3)
            }
        }
        .padding(.top, 16)
        .padding(.bottom, 30)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
                if festive {
                    Sunburst()
                        .fill(rays)
                        .frame(width: 780, height: 780)
                        .rotationEffect(.degrees(spin ? 360 : 0))
                        .offset(y: -50)
                    ConfettiView(count: 28, colors: [.white, .miYellow, .miRed, .miGreen])
                }
            }
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40, style: .continuous))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) { spin = true }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { bob = true }
        }
    }

    private func sparkle(size: CGFloat, x: CGFloat, y: CGFloat, delay: Double) -> some View {
        Image(systemName: "sparkle")
            .font(.system(size: size, weight: .black))
            .foregroundStyle(foreground)
            .scaleEffect(bob ? 1.15 : 0.7)
            .opacity(bob ? 1 : 0.5)
            .offset(x: x, y: y)
            .appearPop(delay: delay)
            .accessibilityHidden(true)
    }

    private func starRow(_ count: Int) -> some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: "star.fill")
                    .font(.system(size: index == 1 ? 42 : 30))
                    .foregroundStyle(index < count ? Color.miYellow : Color.white.opacity(0.35))
                    .shadow(color: Color.black.opacity(index < count ? 0.14 : 0), radius: 0, y: 2)
                    .offset(y: index == 1 ? -6 : 0)
                    .appearPop(delay: 0.4 + Double(index) * 0.16)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 3 stars")
    }
}

/// A reward figure that pops in and counts up.
struct RewardTile: View {
    let symbol: String
    let tint: Color
    let fill: Color
    let value: Int
    var prefix: String = ""
    var suffix: String = ""
    let label: String
    var delay: Double = 0

    @State private var shown: Double = 0

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(tint, in: Circle())
            HStack(spacing: 0) {
                Text(prefix)
                CountingText(value: shown, suffix: suffix)
            }
            .font(.mi(21, .black))
            .foregroundStyle(Color.miInk)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Text(label)
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miInk2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 4)
        .background(fill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .appearPop(delay: delay)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(prefix)\(value)\(suffix) \(label)")
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(delay + 0.2)) { shown = Double(value) }
        }
    }
}

/// A warm one-line message with an icon, shown under the reward tiles.
struct CheerBanner: View {
    let symbol: String
    let tint: Color
    let fill: Color
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(.white, in: Circle())
            Text(text)
                .font(.mi(14, .bold))
                .foregroundStyle(Color.miInk)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(fill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
