# Praxis Lab — 0.1.1 Alpha (4)

Native UIKit prototype for K&D Praxis. Executable: Praxis. Bundle ID: com.karakozduisenbayevapraxis.praxislaboratoryartificialintelligence.

## Run
1. Unzip on a Mac and open Praxis.xcodeproj (not a Swift Playgrounds project).
2. Select the Praxis scheme and an iPhone or iPad simulator; press Cmd+R. For a real device choose your signing team in Signing & Capabilities.
3. The project retains deployment target 12.0 as an experimental goal. Modern Xcode may require raising it to a supported value (e.g. 15.0 for Xcode 26). SDK is selected by installed Xcode. No iOS 12 runtime compatibility claim is made.
4. Create a fictional local account with a unique email and at least eight characters for its test password. Google OAuth is a labeled placeholder. No network access or payment is implemented.

## Features
Local registration/login using Keychain and PBKDF2, local session, home, practice, progress and profile tabs. Three scripted practice scenarios with a five-message demo limit; no AI scores. History is per local account. EN/RU workspace and primary authentication screens; custom light/dark palette, including manual dark mode on iOS 12 (unverified on device). System appearance on iOS 13+. Some validation messages remain English. Offline learning library includes six original draft lessons in both languages, transcripts, exercises, synthetic speech audio (12 AAC files), playback controls and per-account completion state. Audio is generated with eSpeak, not a human recording. App icon assets are original geometric artwork.

## Testing checklist
- Register, log out, log in again; invalid password and duplicate email should fail.
- Switch workspace language and theme. Check text wrapping on narrow iPhone and iPad.
- Open Practice, choose scenario and difficulty, send one or more replies, finish; inspect Progress.
- Open Offline learning library from Home, play/pause/seek audio, mark completed; return to check count. Repeat in Russian.
- Verify history and lesson completion are separate for two fictional accounts.
- Verify Google button explains the missing OAuth configuration.

## Limitations
Swift source syntax parsed on Linux; plist files linted. No Apple SDK, simulator, Xcode build, signing or on-device tests were available. The prior selector conflict was corrected by renaming the scenario handler. This is a native Xcode project, not a drop-in ContentView.swift file. Difficulty selection currently labels the demo and does not implement AI difficulty. Claude, server limits, DLC transactions and cloud accounts remain future work. Audio and educational material are prototype drafts, for review by the product owner. Do not use real passwords or confidential workplace data in the prototype.

## Build 4 — K&D Praxis UI
- No SwiftUI imports or ContentView. PraxisUI.swift contains original UIKit components: header, tab dock, buttons, fields, surfaces, theme tokens.
- WorkspaceTabs is a custom UIViewController container; hidden UINavigationController instances handle push/pop. System controls such as keyboard, text editing, slider, and segmented control remain UIKit for accessibility and compatibility.
- All main screens use a persistent branded header; the four-tab dock uses original drawn icons.
- Test tab switching, back navigation, keyboard, dark mode, and rotation on real devices. The UI has not been rendered or typechecked against an Apple SDK here.
