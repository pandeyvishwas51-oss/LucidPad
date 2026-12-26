<div align="center">

<img src="docs/img/icon.png" width="104" alt="LucidPad app icon">

# LucidPad: a glowing control pad for your Mac trackpad

**Tap right ⌘ once. Your MacBook trackpad becomes a control pad that glows out of the notch.**<br>
Slide for volume and brightness, tap to open apps or record, draw a circle for Mission Control.

**[Download for Mac](https://github.com/pandeyvishwas51-oss/LucidPad/releases/latest/download/LucidPad.dmg)** · [Website](https://pandeyvishwas51-oss.github.io/LucidPad/) · [How to install](#install)

<sub>Free and open source · macOS 15 or later · Apple silicon</sub>

<img src="docs/img/lucidpad-demo.gif" width="760" alt="LucidPad open under the MacBook notch: volume slider lit in pink and blue, buttons for recording and apps, and a circle being drawn in light">

<sub>These are captures of the real app window, on a plain background.</sub>

</div>

## What it does

| On the trackpad | What happens |
|---|---|
| Slide the **right edge** | Volume |
| Slide the **left edge** | Screen brightness |
| **Two fingers**, up or down, on either half | The same sliders, without aiming for the edge |
| Tap the **top row** | Record the screen, record your voice, take a screenshot, play or pause, mute, or open an app |
| **Draw a circle** in the middle | Mission Control |
| Draw a tick, a roof or a corner | Notes, the app's windows, the desktop |

Every button, edge and shape can be changed. A button can also open a link, run a Shortcut, press keys or type text, and each app can have its own layout.

**One tap opens it, one tap closes it.** You don't hold the key while you slide. If you use right ⌘ in a shortcut, the pad stays out of the way.

**Recording is one tap.** Tap Screen or Voice to start, and tap again to stop. The file goes to `Movies/Recordings` on your Mac.

## Install

1. **[Download LucidPad.dmg](https://github.com/pandeyvishwas51-oss/LucidPad/releases/latest/download/LucidPad.dmg)**, open it, and drag **LucidPad** onto **Applications**.
2. Open LucidPad. It isn't notarized by Apple, so macOS stops it the first time. Click **Done**.
3. Go to **System Settings › Privacy & Security**, scroll down, and click **Open Anyway**. You do this once.

If you would rather not trust a download, [build it yourself](#build-it-yourself). It takes one command.

> [!NOTE]
> LucidPad is early. It has been used on one MacBook with a notch. On a screen without a notch the pad hangs from the top edge. If something doesn't respond, open **Trackpad check** in the app and [tell me what it says](https://github.com/pandeyvishwas51-oss/LucidPad/issues).

### Permissions

| You use | macOS asks for |
|---|---|
| Volume, brightness, music, Mission Control, opening apps | Nothing |
| The Screen button | Screen Recording, and the microphone |
| The Voice button | The microphone |
| Buttons that press keys or type, and sliders that scroll, zoom or undo | Accessibility |

## Questions

**How do I change the volume from my Mac trackpad?**
Tap right ⌘ to open LucidPad, then slide one finger along the right edge of the trackpad. Tap right ⌘ again to close it.

**Does it slow down my Mac?**
Closed, it used 0.25% of one CPU core and 46 MB of memory. Open and untouched, about 1% of one core. Both were measured on one MacBook. The app is about 2.5 MB.

**Does the trackpad itself light up?**
No. The glow is on your screen, under the notch. A trackpad has no lights.

**Does it go online?**
No. It has no account, no analytics and no update check. See [PRIVACY.md](PRIVACY.md).

**Why isn't it on the App Store?**
Reading finger positions uses a private part of macOS, which the App Store doesn't allow. A macOS update could also break it until it's fixed.

**Is it a BetterTouchTool alternative?**
Only for this one job. BetterTouchTool does far more. LucidPad is one ready-made pad that you can see while you use it.

## Build it yourself

You need a Mac with Apple silicon, macOS 15 or later, and Apple's Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/pandeyvishwas51-oss/LucidPad.git
cd LucidPad
./build.sh
open LucidPad.app
```

`LucidPad.app/Contents/MacOS/LucidPad --selftest` runs 273 checks. `./dmg.sh` packs the app into `dist/LucidPad.dmg`.

## Credits

LucidPad is a changed version of **[Macropad](https://github.com/irfanabdulhameed/Macropad)** by [Irfan Abdul Hameed](https://github.com/irfanabdulhameed). Macropad provides the foundation: the touch engine, the sliders, the shapes, the app layouts and the settings. If you want the original, hold-a-key version, use Macropad.

What LucidPad adds:

- the glowing glass pad that opens from the notch, drawn with Metal
- one tap to open and close, and two-finger sliding
- one-tap screen and voice recording
- a dark look for the app's own windows

Macropad builds on [HoldPad](https://github.com/Razgas/HoldPad) by Razgas and follows [m1ddc](https://github.com/waydabber/m1ddc) by waydabber. All of them are MIT, and their notices are in [Licences.txt](Resources/Licences.txt). LucidPad was built with [Claude Code](https://claude.com/claude-code).

LucidPad isn't connected to Apple, Anthropic, Google or Lucid Software. App names and icons in the pictures belong to their owners.

## License

[MIT](LICENSE)
