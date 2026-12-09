# RIFT RIVALS — iOS arena shooter / alpha 0.1

Original offline 3D action game inspired by the arena-shooter genre. Not an official Brawl Stars product. All characters, layouts, art and audio are original procedural assets. No third-party SDKs, downloads, ads, real-money purchases or account required.

## Build and run
1. Extract the whole ZIP (keep the `Assets`, `Game` and `.xcodeproj` folders together).
2. On macOS open `RiftRivals.xcodeproj` in Xcode 16 or a compatible newer Xcode. The project uses the installed iOS SDK, not a hard-coded SDK path. Deployment target iOS 15.0.
3. Select the `RiftRivals` scheme, choose an iPhone/iPad simulator, press Run. For a physical device choose your Apple development team under Signing & Capabilities and change the bundle ID if needed.
4. Play in landscape. The game works offline.

**Verification:** The C++ game simulation was compiled and run on Linux: 75 full simulated matches with checks. Project and Info.plist passed plist validation. The iOS app itself has NOT been compiled or run in Xcode: the build environment does not provide macOS or Apple SDKs. Device performance, rendering and signing still require verification on a Mac.

## Play
- Move with left stick. Hold the right stick to shoot, drag it to aim; center auto-aims. Three ammo charges regenerate.
- SUPER charges with damage. Most fighters launch a fan of powerful shots; Orbit heals and shields nearby allies. DASH has a five-second cooldown.
- Take cover behind walls, hide in foliage, collect crystals, health and energy boosts. Team matches have respawns.
- Five game modes: Clash (12 KOs), Crystal Rush (10 crystals held for 12 seconds), Control Zone (capture to 100%), Last Signal (eight combatants and a shrinking ring), Payload Push (escort core to the enemy base).
- Five original arena layouts and themes: Neon Foundry, Sunken Oasis, Frost Station, Crimson Reactor and Verdant Ruins.
- Ten fighters, three bot difficulties, local profile, match history, rank, trophies, earned credits and permanent hero upgrades (levels 1–10).
- English interface, landscape only. No network multiplayer or backend in this version.

## Architecture
`Game/Simulation.hpp` and `.cpp`: portable C++17 simulation, map rules, bot logic, collision, projectile integration, progression modifiers and match objectives.
`Game/App.mm`: Objective-C++ iOS bridge, UIKit menus and touch joysticks, native SceneKit 3D models, lighting, effects, camera, local saves, and AVFoundation audio.
`Assets/Textures`: 15 1536×1536 floor/wall/foliage textures, plus lobby art. `Assets/Icons`: 10 portraits. `Assets/Audio`: 6 original stereo PCM music loops and 18 sound effects. All used by the application. `build_assets.py` regenerates the content with NumPy and Pillow (not required for Xcode).
`Tests/simulation_test.cpp`: headless tests; `Tests/results.txt` records the successful test run.

Run tests independently:
```
clang++ -std=c++17 -O2 -Wall -Wextra Tests/simulation_test.cpp Game/Simulation.cpp -o /tmp/rift_test
/tmp/rift_test
```
