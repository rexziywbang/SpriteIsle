# Sprite Isle

Choose a pixel sprite, preview its animation, then tap **Let’s Go!** to start a Live Activity. The iPhone 18 Pro shows the sprite on the Dynamic Island. Press and hold to expand it and see its number. The same activity appears on the Lock Screen on iPhone and iPad.

[Verified simulator launch](https://github.com/rexziywbang/SpriteIsle/actions/runs/52549297840) · [Full-resolution iPhone 18 Pro screenshot](Docs/iPhone-18-Pro.png) · [Install on your iPhone](#launch-on-your-iphone)

Xcode 27.1 built the **SpriteIsle** Debug scheme and launched it on iPhone 18 Pro with iOS 27.2. The run checked that the Live Activity extension was embedded. The screenshot shows the app’s own preview. Testing interactions on the system island still requires a separate check.

## Launch on the iPhone 18 Pro simulator

Use a Mac with [Xcode 27 or later](https://developer.apple.com/xcode/system-requirements), Python 3, and an iOS 27 simulator runtime. Open Xcode once to finish setup. No external packages, backend, signing team or API key are needed for the simulator.

1. With repository access, select **Code → Download ZIP** and unzip it, or clone with the GitHub CLI.

   ```sh
   gh repo clone rexziywbang/SpriteIsle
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
- **Choose another sprite** in **Browse Pokémon → Add folder**. Select your unzipped [PokeAPI sprites](https://github.com/PokeAPI/sprites) folder in Files, the `sprites/pokemon` directory or a game subfolder. Keep it available in Files. Use **Rescan** after changes.
- **Search** under **Ready** by name or number. Animated front sprites have priority. Choose alternate styles, shiny versions and other poses from the menu below the selected name. Swipe left or right to switch. Tap **Switch Sprite** to update the active session or **End Activity** to stop it.
- **Add single files** with **Add files** for numbered filenames such as `147.gif`, or tap a plus in **All** to assign any filename to a Pokémon. Imports are stored locally and replaced by files with the same number and extension.

The [name index](App/Names.csv) has 1,351 entries from [PokéAPI](https://github.com/PokeAPI/pokeapi/blob/master/data/v2/csv/pokemon.csv). See the [included license](PokeAPI-LICENSE.md). Only the Dratini adaptation is bundled. Other entries require your own sprite files. Supported formats are GIF, PNG, animated PNG and WebP, up to 8 MiB, 512 × 512, 300 frames and 12 million decoded pixels per file.

## Checks and troubleshooting

- `./check` validates the project and plist syntax, sprite decoding, search, folder indexing and the encoded Live Activity payload on macOS.
- [GitHub Actions](https://github.com/rexziywbang/SpriteIsle/actions/workflows/ios.yml) runs the checks, builds and launches the iPhone 18 Pro simulator, verifies that the extension is embedded, and saves a launch screenshot as a workflow artifact. You can also select **Run workflow** manually.
- If `simctl` is missing, select full Xcode or set `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` in your shell with `export`. Install the iOS runtime in Xcode settings and create the iPhone 18 Pro in **Window → Devices and Simulators**. Check with `xcrun simctl list devices available`.
- If the scripts lack execute permission after a ZIP transfer, run `chmod +x check build-and-launch`.
- To verify the actual island, test on a signed iPhone with Live Activities enabled. Start, expand, tap, switch, then end the activity. Also check the reduced-width presentation with another Live Activity running.
