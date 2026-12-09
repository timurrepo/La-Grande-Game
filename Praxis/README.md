# Praxis Lab — 0.1.1 Alpha (8) · Layout Hotfix
K&D Praxis · Swift / UIKit / Praxis UI. Executable: Praxis. Display name: Praxis Lab.
Bundle identifier: `com.karakozduisenbayevapraxis.praxislaboratoryartificialintelligence`.

## Run on a Mac
1. Unzip and open `Praxis.xcodeproj` in Xcode 16.4 (iOS 18.5 SDK). The shared Praxis scheme is included. Choose an iPhone or iPad simulator and press Cmd+R. For physical devices choose your signing team.
2. The deployment target is 12.0 **as a compatibility goal**. Xcode 16.4 may warn or reject unsupported deployment configurations; the setting is intentionally retained. SDK is determined by installed Xcode; no compatibility or successful build is claimed.
3. The project uses UIKit only (no SwiftUI, no Liquid Glass), arm64 for physical iOS devices and Xcode defaults for simulator architectures. It uses no external packages. No Google or Claude keys are bundled.
4. Register with a fictional email and a test password of at least 8 characters. Local accounts are not verified cloud identities. Do not enter real passwords or confidential workplace information.

## Build 8: layout hotfix
Build 7 could collapse all PageController content into a narrow column because the stack width was optional and the horizontal scrolling content guide was not fully constrained. Build 8 pins a content view to all four scroll content edges, requires its width to match the viewport, and pins the stack to both horizontal margins. On phones the margins are normally 20 pt; on wide layouts the content is capped at 640 pt. Layout adapts to rotation and split view. Navigation, local accounts, messages, lessons and data formats are unchanged. No cloud services added.

The runtime layout has not been tested here. To enable optional debug width mismatch logs, add `-PraxisLayoutDiagnostics YES` to the Xcode Run scheme arguments. See TESTING.md for device regression checks.

## Screen inventory (43 UI templates)
The shared auth controller provides separate sign-in and registration screens. Repeated lesson, scenario, DLC and recording details use templates, not inflated screen counts. The tab shell is not counted.

1. Welcome
2. Sign in
3. Register
4. Home
5. Practice / scenario & difficulty configuration
6. Conversation
7. Session summary
8. Progress / history
9. Session detail / transcript
10. Learning library
11. Lesson / narration player
12. Lesson search
13. Saved lessons
14. Profile
15. Edit profile
16. Weekly goals
17. Reflection journal
18. Create / edit reflection
19. Account & security
20. Change password
21. Delete local account
22. Settings (theme and language)
23. Privacy & data
24. About
25. Help
26. Plans & add-ons preview
27. Add-on detail preview
28. Voice studio / recording library
29. Recording detail / editable transcript
30. Voice settings / voice audition
31. Messages inbox
32. Contacts directory
33. Contact details
34. Personal / demo / assistant conversation
35. Assistant home and recent conversations
36. New assistant conversation / topics
37. Assistant information
38. Archived conversations
39. Search messages
40. Conversation details
41. Rename assistant conversation
42. Local sessions
43. Expired-session test

## Features and limits
- Custom compact Praxis UI header, five-tab dock, flat list rows, buttons and text fields, with native UIKit input and accessibility. Light/dark themes, including manual dark mode on iOS 12; system theme on iOS 13+. EN/RU interface; some platform errors and technical labels are English.
- Local registration and login; PBKDF2 password verifier stored in Keychain. Profiles, goals, bookmarks, journal, lesson completion, and practice history are separate per account; stored in UserDefaults, not a secure production database. Local session persistence, password change, account deletion, and learning-history reset. Deletion of separate storage components is not transactional.
- Nine bilingual scripted workplace scenarios (three original categories and six new ones), five responses per demo; difficulty changes two scripted responses. These are not AI-generated or evaluated conversations. History contains actual session duration, difficulty, and transcript for new sessions; old records remain readable. No fake competency scores. Twelve bilingual draft lessons, bookmark/search and completion tracking. Product owner should review educational material before release.
- Voice studio: microphone permission on demand, mono AAC, 60-second recording cap, live level meter and elapsed time; recordings kept in the per-account application support directory, excluded from backup. Playback/seek, delete, speech-to-text, transcript editing, saving/copying, and insertion into a practice reply. Recording stops when leaving its screen. No live AI voice conversation.
- Speech recognition via Apple Speech: when iOS 13+ and the recognizer supports on-device processing, the request requires it. Otherwise the app requests separate approval before allowing network recognition. Speech permissions, language availability and internet requirements vary by device. Recognition may fail; recordings and manual editing remain available. Apple may receive speech when network recognition is explicitly approved. No cloud API from Praxis is used.
- Offline lesson narration: installed Apple voices, preference and voice preview, speed and play/pause. Optional reviewed bundled MP3/M4A preferred when present. No eSpeak or externally generated studio narration included. Audio quality varies with installed voices.
- Google Sign-In is explicitly unconnected; no Apple sign-in. Store is a preview (no prices, charges or entitlement grants). Claude, cloud identity, server quotas and transactions are not implemented.

## Messages and assistant (Build 7)
- Register two fictional accounts on the same device. Account A can send a personal message to B; sign out and sign in as B to see the message and reply. This is local delivery only, not a network messenger. The contact directory includes names and test emails registered on this device. Sign-in and directory entries are not verified. Old accounts appear after their next sign-in.
- Separate mailbox history, unread count, archive, search and deletion per account. Removing a local conversation/account does not remove the recipient's copy. Local data in UserDefaults is not end-to-end encrypted or production-secure; use only fictional data. Do not reuse a deleted account email for another identity in testing.
- Two clearly labelled fictional partners and a rule-based assistant with multiple chat histories, topic prompts, rename, archive and deletion. No LLM, AI scores or cloud access. Chat input supports voice transcription from the existing studio; tap a message to copy or read aloud using Apple speech.
- Local sessions screen and explicit simulated session-expiry flow; no server token management.
- No SwiftUI, no Liquid Glass. New layout is original UIKit code with compact flat navigation and fewer decorative cards. No actual simulator screenshot or runtime UI verification.
- Mailbox tests can be run using `swiftc Praxis/ChatStore.swift Tools/main.swift -o /tmp/praxis-mail-tests && /tmp/praxis-mail-tests`.

## Optional studio narration
Place approved recordings in `Praxis/LearningLibrary/lesson-N-en.mp3` / `lesson-N-ru.mp3` (or m4a), N=1..12. The folder is already in target resources. Use the existing `Tools/generate_narration.py` with authorized ElevenLabs credentials if desired; start with `--lesson 1 --dry-run`, remove dry-run only when ready to spend credits. API key stays on the developer machine; never bundle it. Review voice rights and quality. No generated recordings included.

## QA
See `TESTING.md`. `python3 Tools/check_project.py` validates the resource catalog, build references, app metadata, route definitions and archive contents locally. Swift syntax was parsed with Linux Swift; plist syntax validated. Foundation-only mailbox tests executed on Linux. UIKit/AVFoundation/Speech were not typechecked, compiled or run using Apple's SDK. Xcode simulator/device and actual audio/recognition tests are pending.
