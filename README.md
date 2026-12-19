# Perch for Mac

A free and open-source radial launcher that puts apps, files, folders, and websites one shortcut away.

[Website](https://sl87piyush.github.io/perch/) · [Download v1.1](https://github.com/sl87piyush/perch/releases/tag/v1.1.0) · [Report an issue](https://github.com/sl87piyush/perch/issues)

## Demo and screenshots

[Watch the Perch demo (11 seconds)](https://sl87piyush.github.io/perch/assets/demo/perch-demo.mp4). See the Obsidian Glass wheel open on the desktop and switch between pinned shortcuts and apps.

![Perch Wheel tab showing the live radial launcher preview and pinned shortcuts](docs/assets/demo/wheel.png)

| Preferences | Keyboard shortcuts |
| --- | --- |
| ![Perch Preferences showing the live wheel preview and appearance sliders](docs/assets/demo/preferences.png) | ![Perch Shortcuts showing keyboard commands for wheel navigation and actions](docs/assets/demo/shortcuts.png) |

## Install

Perch 1.1 requires an Apple silicon Mac with macOS 14 or later. Download `Perch-1.1-arm64.dmg` from [Releases](https://github.com/sl87piyush/perch/releases/latest), open it, and drag **Perch** into **Applications**.

The current release uses an ad hoc signature. Apple has yet to notarize it, so macOS may show an unidentified-developer warning. [Read Apple’s guidance](https://support.apple.com/en-us/102445).

## Use Perch

- Press **Control–Option–Space** or click the Perch icon in the menu bar. Right-click the icon for Preferences and Quit.
- In **Wheel**, choose **Add Item** to pin an app, file, folder, or website. Use the arrow buttons to reorder items, or switch to the **Running** and **Recent** modes.
- Open **Appearance…** for a live size preview. Set the wheel’s diameter, ring width, icon size, and position.
- Use the left and right arrow keys to select an item, **Return** to open it, **[** and **]** to switch modes, and **Escape** to clear selection or close the wheel.
- The optional **Double-press ⌘⌥** gesture can require Accessibility permission while another app is active. Press **Shortcuts** in Perch for the full list of shortcuts.
- Use **Wheel Preset** to import or export your pinned items and appearance. Perch stores its settings locally.

## Build from source

With Xcode or the macOS Command Line Tools installed, run:

```sh
./script/build_and_run.sh
```

The script stages and opens `dist/Perch.app`. Pass `--build` to stage the app without opening it. The static website lives in `docs/`.

## License

Perch is available under the [MIT License](LICENSE). Read the [privacy policy](https://sl87piyush.github.io/perch/privacy.html).
