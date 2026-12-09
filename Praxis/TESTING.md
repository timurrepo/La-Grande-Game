# Build 8 acceptance tests (manual — not yet executed on Apple hardware)
Use synthetic data. Test iPhone compact width and iPad, both themes and languages, iOS 12 hardware if a compatible build is possible, plus a supported modern iOS simulator/device. Real microphone testing requires a device.

| Area | Test | Expected |
|---|---|---|
| Build | Open shared Praxis scheme; inspect target and deployment settings | Praxis.app, bundle ID preserved, build 8, ARM64 device setting |
| Registration | Create a test account, attempt duplicate and invalid email/password | Valid account opens Home; invalid input rejected |
| Session | Quit/relaunch, sign out, sign in with wrong then correct password | Session restored; wrong password rejected |
| Account isolation | Use two test accounts; create a note, goal, recording and session in A | B cannot see A's data through the app |
| Profile | Change name, role, company and bio; relaunch | Edited fields persist |
| Goals | Set target, complete a practice this week | Weekly count reflects actual activity |
| Practice | Open each of 9 scenarios, try all difficulties, send five replies | Correct scenario prompts; difficulty variation; limit enforced |
| History | Finish session, inspect progress and transcript | Actual turns, duration, dialogue; no AI score |
| Learning | Search in both languages, bookmark, open, complete, remove bookmark | Search and completion persist correctly |
| Audio | Play/pause narration; audition voice and adjust speed | Installed voice speaks; no eSpeak |
| Microphone | Deny permission then grant in Settings; record 3–5 seconds | Graceful error, then saved audio clip and level meter |
| Voice cap | Record for 60 seconds; leave screen mid-recording | Stops at cap or on exit; clip playable |
| Playback | Seek, pause, resume, finish | Timeline and button state update |
| Transcription | Deny speech permission; test on-device language; test network consent | No unauthorized recognition; local request required when supported |
| Transcript | Edit, save, reopen, copy, insert into practice | Text persists and appears in reply editor |
| Deletion | Delete a recording; verify it is gone | File and list entry removed |
| Password | Try invalid old password then valid password change | Invalid rejected; new password works |
| Account deletion | Confirm using password | Account and associated data removed; welcome screen |
| UI | Rotate, switch tabs, navigate back, show keyboard, use larger text | No clipped labels or inaccessible controls |
| Store | Open all add-on details | Clearly marked preview; no purchase or entitlement |
| Privacy | Deny network recognition, test airplane mode | Local recording and offline lessons work subject to installed voices |

Static verification does not establish successful compilation or runtime behavior. Record OS, device, SDK, expected/actual results, and screenshots for any defect.

## Build 7 manual additions

| Area | Test | Expected |
|---|---|---|
| Messages | Register A and B; send A→B; sign in as B | B sees one unread message; opens thread and replies |
| Inbox | Send reply, switch accounts, archive, search, restore | Correct per-account history and unread count |
| Assistant | Start two topic chats, rename, archive, delete one | Histories independent; clear offline/demo labels |
| Chat composer | Type long text, rotate, show keyboard, voice input | Composer remains visible; editable transcript inserted |
| Chat speech | Tap bubble, copy/read aloud | Correct selected message copied/spoken |
| Session | Simulate expiry, sign in again | Login required; local data retained |
| Account deletion | Delete account A | A mailbox and directory entry gone; B's copy retained |

Foundation-only mailbox automated tests are separate from these unexecuted manual UI tests.

## Build 8 layout regression (manual, pending device execution)

- Open Home, Practice, Progress, Messages and Profile at 320, 375, 390 and 430 pt portrait widths; check that content uses the safe width minus 40 pt, with no character-by-character wrapping or horizontal scrolling.
- Open registration, library, assistant list, settings, edit profile and voice studio; check the same width behavior.
- Rotate a phone and resize iPad split view. On wide layouts the content should be centered and no wider than 640 pt. Header and content should align.
- Use Russian and English, both themes and large Dynamic Type; text should remain visible and rows should grow vertically as needed.
- Type in a profile field or journal editor; the focused input should scroll above the keyboard. Close the keyboard and verify the bottom inset resets.
- Install over Build 7 with the same signing team and bundle ID; verify account and message history remain.
- Optional debug launch arguments: `-PraxisLayoutDiagnostics YES`; inspect console for layout mismatch messages. Check for UIKit unsatisfiable constraints separately.
