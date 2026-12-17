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
| Paywall | Premium screen with yearly / weekly plans, sold through StoreKit 2 (`Micabo/Store/Store.swift`) |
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

## Progress

Everything the learner does is kept on the device (`App/AppModel.swift`).

- Review uses spaced repetition: each word or phrase sits in a box from 1 to 5 and comes back after 1, 2, 4, 8 or 16 days; a miss sends it back to box 1.
- Write lists the characters of the finished lessons. Tracing checks each stroke against the stroke order data (start, end, direction and length).
- A checkpoint is a graded test on its chapter (listening, words, tones, writing); 70% passes.
- Profile shows the real streak, the words learned over four weeks and five weeks of activity.

## Hearts

Free learners have three hearts (`AppModel`, `Micabo/Hearts/HeartsView.swift`). A mistake in a lesson or a checkpoint
costs one; with none left the lesson waits. One heart comes back every three hours and finishing a review wins one
back. Premium has no limit. Hearts are kept on the device, not synced.

## Languages

The app runs in English and in French, following the language of the phone.

- Interface: `Micabo/Localizable.xcstrings`. SwiftUI literals are looked up automatically; plain `String`s shown to the
  user are written `String(localized: "…")`.
- Course: each `chapterNN.json` has a `chapterNN.fr.json` next to it with the same Chinese and French glosses, stories
  and notes (`extras.fr.json` and `strokes.fr.json` likewise). `CourseLanguage` in `Content/Content.swift` picks the file.

## Accounts

Sign-in is real: Apple (native sheet) and Google (system web session with PKCE), both through
Supabase Auth over plain HTTP (`Micabo/Auth/`, no SDK). The session lives in the keychain. Once signed in, progress
is saved to the `micabo_progress` table (`supabase/micabo_progress.sql`) and merged on every device: nothing is
overwritten, sets are joined and counts keep the larger value. Settings has sign out and account deletion.

The project is the one the previous Micabo app used, so existing accounts work. `Micabo-Info.plist` declares the
`micabo://auth-callback` return scheme and `Micabo.entitlements` the Sign in with Apple capability.

## Still placeholder

- Speaking exercises are listen-and-repeat: the microphone is not used and nothing is graded.
- Light appearance only.
- Text face is SF Rounded; change `Font.mi` in `DesignSystem/Theme.swift` to use another font.

## Content

Lessons are data, not screens. `Micabo/Resources/chapterNN.json` holds the words, sentences and traced
character of each lesson. There are thirty-two chapters, which together cover the 150 words of HSK 1. A lesson is `characters` (picture-like characters, then combined),
`phrases` (whole sentences, never grammar words on their own) or `mixed` (pictured words, then sentences); `Content/LessonEngine.swift` turns a lesson into its exercises. On top of the fixed core, each lesson draws two extra modules by its position in the course (speed pairs, character pieces, odd one out, find the question, true-or-false round), so neighbouring lessons do not play alike; their hand-written data is in `Resources/extras.json`. Each chapter also
has a `story` (five illustrated sentences made of the chapter's words, then two comprehension questions) shown after its last lesson, and about
every other chapter a `note` (a short culture card from Mika, nothing to answer) shown after its second lesson; both live in `Story/StoryView.swift`. To add a
chapter, add a `chapterNN.json` with the same shape and list it in `ContentStore`.

Stroke outlines and stroke order in `Micabo/Resources/strokes.json` come from
[Make Me a Hanzi](https://github.com/skishore/makemeahanzi), derived from Arphic fonts and distributed
under the Arphic Public License (`Micabo/Resources/strokes-LICENSE.txt`).
