# Micabo

Learn to speak and write Chinese, 5 minutes a day. Native iOS app (SwiftUI).

This is the first shell of the app: every screen of the "Version finale" design is built and navigable, with placeholder content and no backend.

## Run it

1. Open `Micabo.xcodeproj` in Xcode 16 or later.
2. Pick your team under *Signing & Capabilities* (bundle ID: `com.micabo.ios`).
3. Run on an iPhone simulator or device (iOS 17+).

To see the onboarding again: Profile → gear → *Restart onboarding*.

## What is in the shell

| Area | Screens |
| --- | --- |
| Onboarding | 23 steps: welcome, 3 intro slides, questions, "Chinese in 60 seconds", plan, hold-to-commit, reminder, account |
| Paywall | Premium screen with yearly / monthly plans |
| Learn | Course path for the current chapter |
| Lesson | Listen and choose, build the sentence, say the tone, lesson complete |
| Checkpoint | Result screen with the upsell to the next chapter |
| Review | Due today, word strength, filters |
| Write | Character collection and tracing practice |
| Profile | Streak, words learned chart, activity, settings |

## Project layout

```
Micabo/
  App/            entry point, app state, root and tab views
  DesignSystem/   colors, type, motion, haptics, shared components, tracing board
  Onboarding/     flow container and the 23 steps
  Paywall/ Learn/ Lesson/ Review/ Write/ Profile/
  Resources/      dotted map data used by the intro slides
```

The Xcode project uses a synchronized folder, so any file added under `Micabo/` is picked up automatically.

## Native behaviour

- Haptics on every interaction, all routed through `Haptics` (`DesignSystem/Haptics.swift`) and switchable in Settings.
- Spring animations, staggered entrances, draw-on charts, confetti. All honor Reduce Motion.
- Dynamic Type, VoiceOver labels, 44pt touch targets.
- Native tab bar, navigation bars, menus, sheets, confirmation dialogs, date picker and Swift Charts.
- Chinese audio uses the system voice (`AVSpeechSynthesizer`) until real recordings exist.
- Daily reminders are real local notifications (`UNUserNotificationCenter`).

## Still placeholder

- Lesson, review and character content is hard-coded sample data.
- Sign in (Apple, Google, email) only moves to the next screen.
- Purchases are not wired to StoreKit; prices show "—".
- Speaking exercises are listen-and-repeat: the microphone is not used and nothing is graded.
- Tracing collects strokes but does not check them against the character.
- Light appearance only.
- Text face is SF Rounded; change `Font.mi` in `DesignSystem/Theme.swift` to use another font.

## Content

Lessons are data, not screens. `Micabo/Resources/chapterNN.json` holds the words, sentences and traced
character of each lesson. There are twenty-two chapters. A lesson is `characters` (picture-like characters, then combined),
`phrases` (whole sentences, never grammar words on their own) or `mixed` (pictured words, then sentences); `Content/LessonEngine.swift` turns a lesson into its exercises. To add a
chapter, add a `chapterNN.json` with the same shape and list it in `ContentStore`.

Stroke outlines and stroke order in `Micabo/Resources/strokes.json` come from
[Make Me a Hanzi](https://github.com/skishore/makemeahanzi), derived from Arphic fonts and distributed
under the Arphic Public License (`Micabo/Resources/strokes-LICENSE.txt`).
