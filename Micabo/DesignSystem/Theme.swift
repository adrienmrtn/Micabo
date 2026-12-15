import SwiftUI
import UIKit

// MARK: - Colors

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    // Brand
    static let miBlue = Color(hex: 0x1376E8)
    static let miBlueDark = Color(hex: 0x0B5BBB)
    static let miBlueDeep = Color(hex: 0x0B4FA8)
    static let miBlueMid = Color(hex: 0x5B9DF0)
    static let miBlueLight = Color(hex: 0xB5D4F4)
    static let miBlueTint = Color(hex: 0xE3EEFD)
    static let miBlueSoft = Color(hex: 0xF3F8FE)
    static let miNavy = Color(hex: 0x0E1A2E)

    // Text
    static let miInk = Color(hex: 0x252B2F)
    static let miInk2 = Color(hex: 0x4A5560)
    static let miMuted = Color(hex: 0x5E6B75)
    static let miMuted2 = Color(hex: 0x6B7882)
    static let miFaint = Color(hex: 0x8A97A2)

    // Surfaces and lines
    static let miLine = Color(hex: 0xE1E8ED)
    static let miLineStrong = Color(hex: 0xB9C6D1)
    static let miTrack = Color(hex: 0xE8ECF0)
    static let miFill = Color(hex: 0xF2F5F7)
    static let miDot = Color(hex: 0xD6DEE6)
    static let miPaper = Color(hex: 0xFFFBF3)

    // Feedback
    static let miGreen = Color(hex: 0x11C77A)
    static let miGreenDark = Color(hex: 0x0A7A4B)
    static let miGreenDeep = Color(hex: 0x0A5C39)
    static let miGreenSoft = Color(hex: 0xDDF7EA)
    static let miYellow = Color(hex: 0xFFBF2E)
    static let miYellowDark = Color(hex: 0xE3A008)
    static let miYellowSoft = Color(hex: 0xFFF2CE)
    static let miYellowPale = Color(hex: 0xFFF8E6)
    static let miYellowInk = Color(hex: 0x5E4A10)
    static let miRed = Color(hex: 0xE8402F)
    static let miRedDark = Color(hex: 0xB3261E)
    static let miRedDeep = Color(hex: 0x8C1D18)
    static let miRedSoft = Color(hex: 0xFDECEA)
    static let miOrange = Color(hex: 0xFF8A1F)
    static let miOrangeSoft = Color(hex: 0xFFF1E3)
}

// MARK: - Type

extension Font {
    /// Brand text face: SF Rounded, scaled with Dynamic Type.
    /// Swap this one helper to move the whole app to a custom font.
    static func mi(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: UIFontMetrics.default.scaledValue(for: size), weight: weight, design: .rounded)
    }

    /// Chinese characters: system face (PingFang SC), never rounded.
    static func hanzi(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

// MARK: - Motion

extension Animation {
    static let miSnappy = Animation.spring(response: 0.32, dampingFraction: 0.72)
    static let miBouncy = Animation.spring(response: 0.45, dampingFraction: 0.6)
    static let miSmooth = Animation.spring(response: 0.5, dampingFraction: 0.86)
}

/// Fades and lifts content in once, with an optional delay. Honors Reduce Motion.
struct AppearModifier: ViewModifier {
    let delay: Double
    let offset: CGFloat
    let scale: CGFloat
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : offset)
            .scaleEffect(shown || reduceMotion ? 1 : scale)
            .onAppear {
                withAnimation(.miSmooth.delay(delay)) { shown = true }
            }
    }
}

extension View {
    /// Slide up and fade in.
    func appearUp(delay: Double = 0) -> some View {
        modifier(AppearModifier(delay: delay, offset: 18, scale: 1))
    }

    /// Pop in from half size.
    func appearPop(delay: Double = 0) -> some View {
        modifier(AppearModifier(delay: delay, offset: 0, scale: 0.5))
    }
}

/// Horizontal shake, driven by an incrementing trigger. Used for wrong answers.
struct ShakeEffect: GeometryEffect {
    var travel: CGFloat = 8
    var shakes: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(translationX: travel * sin(animatableData * .pi * shakes * 2), y: 0)
        )
    }
}

extension View {
    func shake(trigger: Int) -> some View {
        modifier(ShakeEffect(animatableData: CGFloat(trigger)))
    }
}
