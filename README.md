# Sprite Isle

Open **Browse Pokémon → All**, search by name or number, and tap a sprite. The first launch lists **1,025 Pokémon**, **326 named alternate forms** and **7 additional icon IDs**. You need an internet connection to open the GitHub versions. The included Dratini works offline.

Tap **Let’s Go!** and go Home. On an iPhone with Dynamic Island, press and hold the island to see the number, then tap the sprite to change its pose. On iPad and other iPhones, use the Lock Screen.

[Launch on an iPhone](#launch-on-your-iphone) · [Simulator screenshot](Docs/iPhone-18-Pro.png) · [Background test](#what-happens-when-i-swipe-the-app-away)

## What happens when I swipe the app away?

The GIF loops in the open app. The system Live Activity holds a single pose between updates. iOS can keep displaying that pose after the app process stops. The app uses no background audio, location or polling. Apple limits [animation around updates to two seconds](https://developer.apple.com/documentation/widgetkit/animating-data-updates-in-widgets-and-live-activities) and a [Live Activity to eight hours](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities). A person or the system can dismiss it sooner.

The [iPhone 16 Pro simulator test](https://github.com/rexziywbang/SpriteIsle/actions/runs/52559612787) on iOS 18.6 showed Dratini on the Home Screen, expanded the island, and swiped the app card away. XCTest confirmed the app had stopped and captured Dratini still visible four seconds later. The test also selected Bulbasaur online. This is a short simulator check. It does not verify a physical phone or an eight-hour session.

| Expanded Dynamic Island | After force-quitting Sprite Isle |
| :---: | :---: |
| <img src="Docs/Expanded.png" width="235" alt="Expanded island with Dratini on the left and No. 147 on the right"> | <img src="Docs/AfterSwipe.png" width="235" alt="Dratini in the compact island on the Home Screen after closing Sprite Isle"> |

## Launch on the iPhone 18 Pro simulator

Use a Mac with [Xcode 27 or later](https://developer.apple.com/xcode/system-requirements), Python 3, and an iOS 27 simulator runtime. Open Xcode once to finish setup. No external packages, backend, signing team or API key are needed for the simulator.

1. Select **Code → Download ZIP** and unzip it, or clone the repository.

   ```sh
   git clone https://github.com/rexziywbang/SpriteIsle.git
   cd SpriteIsle
   ```

2. In the project folder, run the checks and launch the app.

   ```sh
   ./check
   ./build-and-launch --device 'iPhone 18 Pro' --screenshot launch.png
   ```

The launcher uses `xcodebuild` with `SpriteIsle.xcodeproj`, the shared **SpriteIsle** scheme, and **Debug**. It builds the app and the **SpriteIsland** widget extension, boots the simulator, installs the app, then launches it. The screenshot flag is optional.

For a local **Build** action, use the repository root as the working directory and `./build-and-launch --device "iPhone 18 Pro"` as the command. This requires that exact simulator. Without arguments, the launcher prefers iPhone 18 Pro and reports any fallback. You can also pass a simulator UDID to `--device`.

## Launch on your iPhone

1. Connect your iPhone to the Mac, unlock it, and approve pairing. Enable **Developer Mode** in **Settings → Privacy & Security** when prompted. See [Apple’s device setup instructions](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device).
2. Run `open SpriteIsle.xcodeproj`. Add your Apple account in Xcode settings. Select the blue project icon, choose the **project** under **PROJECT**, then search **Build Settings** for `APP_BUNDLE_ID`. Set it to a unique identifier such as `com.yourname.SpriteIsle`. The extension automatically appends `.Island`.
3. Under **TARGETS**, select **SpriteIsle**, open **Signing & Capabilities**, enable automatic signing and select your team. Repeat for **SpriteIsland** with the same team.
4. Select the **SpriteIsle** scheme, pick your connected iPhone as the run destination, and press **⌘R**. Allow Live Activities when asked.

The deployment target is iOS and iPadOS 17. The source is ready for local development. Distribution through TestFlight or the App Store requires your own Apple signing and distribution setup.

## Try it

<img src="Docs/Preview.gif" width="235" alt="In-app preview of Dratini and the expanded number label">

- **Start** with the included Dratini animation, adapted from the supplied screenshots. Tap the black preview to expand it. Tap **Let’s Go!**, then return to the Home Screen to see the system Live Activity.
- **Interact** by pressing and holding the island, then tapping the sprite for a brief reaction. The app loops the GIF. The [system limits Live Activity animations to two seconds](https://developer.apple.com/documentation/widgetkit/animating-data-updates-in-widgets-and-live-activities). On iOS 27 the sprite scales down [when other activities share the island](https://developer.apple.com/documentation/swiftui/environmentvalues/isdynamicislandlimitedinwidth).
- **Browse online** with **Browse Pokémon → All**. Search by name or number and tap a result. The first launch includes the full index. Only visible thumbnails and selected images load from GitHub. Swipe on the main screen to move to the next Pokémon.
- **Pick a version** by tapping the label below the name. Search for a game, named form, back pose or shiny version. Dratini starts with the bundled adaptation. Open **Starter** to choose one of its repository versions. Tap **Switch Sprite** to update the active session or **End Activity** to stop it.
- **Use local files** with **On device**. Dratini works offline. To add other Pokémon, use **Add files** for numbered filenames such as `147.gif`, or touch and hold a tile and choose **Add my own file**. Imports are stored locally and replaced by files with the same number and extension. Use **Add folder** to link a folder of numbered sprites in Files, and **Rescan** after changes. Local files take precedence.

### Catalog coverage

The bundled [file index](App/RemoteIndex.json) references [this PokéAPI sprite revision](https://github.com/PokeAPI/sprites/tree/98a4cf94388cbe17071e060640be8a217a1c7a93/sprites/pokemon). It contains 1,358 numbered choices. The [PokéAPI name table](https://github.com/PokeAPI/pokeapi/blob/master/data/v2/csv/pokemon.csv) supplies 1,025 species and 326 alternate forms. Seven additional icon IDs have number labels. Files with suffixes such as `201-b.png` appear in the version picker. See the [included license](PokeAPI-LICENSE.md).

All 1,025 species have a front GIF path. In total, 1,343 numbered choices have GIFs. The other 15 have WebP or still image options. Every numbered choice has a PNG fallback if an animation cannot be decoded. The app reads existing media from GitHub on demand using an in-memory cache. Opening remote sprites requires a connection, and availability depends on GitHub. The app never uploads imported files. Each decoded file is limited to 8 MiB, 512 × 512, 300 frames and 12 million decoded pixels.

To update the path snapshot, maintainers with Python 3 and an authenticated GitHub CLI can run `python3 Tools/index-sprites.py` from the project root and then `./check`. The tool reads Git tree metadata. Users need no GitHub token in the app.

## Checks and troubleshooting

- `./check` validates the project and plist syntax, sprite decoding, search, remote ID and GIF path coverage, folder indexing and the encoded Live Activity payload on macOS.
- [GitHub Actions](https://github.com/rexziywbang/SpriteIsle/actions/workflows/ios.yml) runs the checks, builds and launches the iPhone 18 Pro simulator, verifies that the extension is embedded, and saves a launch screenshot. An XCUITest checks the sprite pixels in the compact island after going Home and again after swiping the app away. It waits for the app process to stop, relaunches it and tests starting a session with an online sprite. The screenshots are in the **Activity** artifact. You can also select **Run workflow** manually.
- If `simctl` is missing, select full Xcode or set `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` in your shell with `export`. Install the iOS runtime in Xcode settings and create the iPhone 18 Pro in **Window → Devices and Simulators**. Check with `xcrun simctl list devices available`.
- If the scripts lack execute permission after a ZIP transfer, run `chmod +x check build-and-launch`.
- To verify the actual island, test on a signed iPhone with Live Activities enabled. Start, expand, tap, switch, then end the activity. Also check the reduced-width presentation with another Live Activity running.
