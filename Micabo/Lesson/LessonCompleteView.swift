import SwiftUI

/// End of lesson: rewards, streak and the words just learned.
struct LessonCompleteView: View {
    let onContinue: () -> Void

    @EnvironmentObject private var model: AppModel
    @State private var points = 0

    private let words: [(hanzi: String, pinyin: String, note: String)] = [
        ("面", "miàn", "noodles"),
        ("碗", "wǎn", "bowl · review tomorrow"),
        ("要", "yào", "to want")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                    .padding(.top, 28)

                VStack(spacing: 4) {
                    Text("Lesson complete!")
                        .font(.mi(30, .black))
                        .foregroundStyle(Color.miInk)
                    Text("你真棒！")
                        .font(.hanzi(18))
                        .foregroundStyle(Color.miBlue)
                    Text("Nǐ zhēn bàng · You're doing great")
                        .font(.mi(14, .bold))
                        .foregroundStyle(Color.miMuted)
                }
                .multilineTextAlignment(.center)
                .padding(.top, 14)
                .appearUp(delay: 0.25)

                HStack(spacing: 10) {
                    stat(symbol: "diamond.fill", tint: .miBlue, fill: .miBlueSoft, value: "+\(points)", label: "points")
                    stat(symbol: "flame.fill", tint: .miOrange, fill: .miOrangeSoft, value: "\(model.streak)", label: "day streak")
                    stat(symbol: "book.closed.fill", tint: .miGreenDark, fill: .miGreenSoft, value: "\(words.count)", label: "new words")
                }
                .padding(.top, 22)
                .appearUp(delay: 0.4)

                VStack(spacing: 0) {
                    ForEach(words.indices, id: \.self) { index in
                        let word = words[index]
                        HStack(spacing: 12) {
                            Text(word.hanzi)
                                .font(.hanzi(24))
                                .foregroundStyle(Color.miInk)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(word.pinyin)
                                    .font(.mi(15, .heavy))
                                    .foregroundStyle(Color.miInk)
                                Text(word.note)
                                    .font(.mi(13, .semibold))
                                    .foregroundStyle(Color.miMuted)
                            }
                            Spacer()
                            SpeakButton(text: word.hanzi)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 60)
                        if index < words.count - 1 {
                            Divider().overlay(Color.miLine).padding(.leading, 58)
                        }
                    }
                }
                .cardBorder(radius: 20)
                .padding(.top, 18)
                .appearUp(delay: 0.55)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            ConfettiView()
                .frame(height: 420)
                .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton("Continue", action: onContinue)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color.white)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(0.5)) { points = 20 }
        }
    }

    private var hero: some View {
        ZStack {
            Circle()
                .fill(Color.miBlueSoft)
                .frame(width: 128, height: 128)
            BowlIllustration()
                .frame(width: 120)
                .offset(y: 8)
            Image(systemName: "star.fill")
                .font(.system(size: 22))
                .foregroundStyle(Color.miYellow)
                .offset(y: -66)
                .appearPop(delay: 0.35)
        }
        .frame(height: 150)
        .appearPop(delay: 0.05)
        .accessibilityHidden(true)
    }

    private func stat(symbol: String, tint: Color, fill: Color, value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(tint)
            Text(value)
                .font(.mi(20, .black))
                .foregroundStyle(Color.miInk)
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(label)
                .font(.mi(12, .bold))
                .foregroundStyle(Color.miInk2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Chapter checkpoint result, with the upsell to the next (premium) chapter.
struct CheckpointView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showPaywall = false

    private let skills: [(title: String, note: String?, score: String, passed: Bool)] = [
        ("Listening", nil, "3/3", true),
        ("Words & sentences", nil, "3/3", true),
        ("Tones", "added to Review", "2/3", false),
        ("Writing", nil, "1/1", true)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                medal
                    .padding(.top, 8)

                Text("Checkpoint passed!")
                    .font(.mi(28, .black))
                    .foregroundStyle(Color.miInk)
                    .padding(.top, 10)
                    .appearUp(delay: 0.25)
                Text("Chapter 3 · Ordering food · 9/10")
                    .font(.mi(15, .bold))
                    .foregroundStyle(Color.miYellowInk)
                    .padding(.top, 2)
                    .appearUp(delay: 0.3)

                VStack(spacing: 0) {
                    ForEach(skills.indices, id: \.self) { index in
                        skillRow(index)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .cardBorder(radius: 20)
                .padding(.top, 22)
                .appearUp(delay: 0.4)

                HStack(spacing: 12) {
                    Text("买")
                        .font(.hanzi(22))
                        .foregroundStyle(Color.miInk)
                        .frame(width: 48, height: 48)
                        .background(.white, in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Eyebrow("Up next · Chapter 4")
                        Text("At the market")
                            .font(.mi(17, .black))
                            .foregroundStyle(Color.miInk)
                    }
                    Spacer(minLength: 4)
                    HStack(spacing: 4) {
                        Image(systemName: "crown.fill").font(.system(size: 10))
                        Text("Premium").font(.mi(12, .black))
                    }
                    .foregroundStyle(Color.miYellowInk)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Color.miYellowSoft, in: Capsule())
                }
                .padding(14)
                .background(Color.miBlueSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.top, 14)
                .appearUp(delay: 0.5)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) {
            Color.miYellowSoft
                .frame(height: 300)
                .ignoresSafeArea(edges: .top)
        }
        .background(Color.white)
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                IconButton(systemName: "xmark", iconSize: 18, foreground: .miYellowInk, label: "Close") {
                    dismiss()
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .frame(height: 48)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                PrimaryButton("Unlock Chapter 4") { showPaywall = true }
                LinkButton("Back to my path") { dismiss() }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .background(Color.white)
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView { showPaywall = false }
        }
        .onAppear { Haptics.success() }
    }

    private var medal: some View {
        ZStack {
            HStack(spacing: 18) {
                ribbon.rotationEffect(.degrees(14))
                ribbon.rotationEffect(.degrees(-14))
            }
            .offset(y: 44)
            Circle()
                .fill(Color.miYellow)
                .frame(width: 104, height: 104)
            Circle()
                .fill(Color.miYellowDark)
                .frame(width: 80, height: 80)
            Image(systemName: "star.fill")
                .font(.system(size: 42))
                .foregroundStyle(.white)
        }
        .frame(height: 150)
        .appearPop(delay: 0.05)
        .accessibilityHidden(true)
    }

    private var ribbon: some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(Color.miRed)
            .frame(width: 22, height: 46)
    }

    private func skillRow(_ index: Int) -> some View {
        let skill = skills[index]
        return HStack(spacing: 12) {
            if skill.passed {
                CheckMark(size: 26, color: .miGreen)
            } else {
                Text("!")
                    .font(.mi(14, .black))
                    .foregroundStyle(Color.miYellowInk)
                    .frame(width: 26, height: 26)
                    .background(Color.miYellow, in: Circle())
            }
            HStack(spacing: 4) {
                Text(skill.title)
                    .font(.mi(15, .heavy))
                    .foregroundStyle(Color.miInk)
                if let note = skill.note {
                    Text("· \(note)")
                        .font(.mi(12, .bold))
                        .foregroundStyle(Color.miYellowInk)
                }
            }
            Spacer()
            Text(skill.score)
                .font(.mi(14, .heavy))
                .foregroundStyle(Color.miMuted)
                .monospacedDigit()
        }
        .frame(minHeight: 44)
        .appearUp(delay: 0.45 + Double(index) * 0.06)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    CheckpointView()
}
