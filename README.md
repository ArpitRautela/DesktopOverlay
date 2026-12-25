# DesktopOverlay

A tiny macOS app that shows your own image on every screen, above the system
wallpaper and below the desktop icons. It doesn't change any system settings.

## Features

- Covers all connected displays and adapts when you plug one in or out
- Reloads the image when you replace it (within about half a second)
- Desktop icons stay visible and clickable
- Quit from anywhere with <kbd>Control</kbd> + <kbd>Option</kbd> + <kbd>Command</kbd> + <kbd>Q</kbd>
- Runs in the background, one copy at a time
- No network access, no dependencies

## Requirements

macOS with Apple's Command Line Tools:

```sh
xcode-select --install
```

## Getting started

```sh
git clone https://github.com/ArpitRautela/desktop-overlay.git
cd desktop-overlay
cp /path/to/your/image.jpg wallpaper.jpg
swiftc -O main.swift -o DesktopOverlay
./DesktopOverlay
```

The image must be next to the program and named `wallpaper.<ext>`, where the
extension is one of `jpg`, `jpeg`, `png`, `heic`, `tiff`, `bmp` or `webp`.
If there are several, the most recently modified one is shown.

## Usage

| To | Do this |
| --- | --- |
| Change the image | Replace the `wallpaper.*` file |
| Quit | The shortcut above, or **Overlay → Quit** in the menu bar |
| Start again | `./DesktopOverlay` |

## Troubleshooting

- **A new image doesn't appear:** its file date may be older than the current
  one. Run `touch` on it.
- **A shade or color behind the menu bar:** macOS draws the menu bar itself.
  Check **System Settings → Menu Bar → Show menu bar background**. Its tint
  follows your system wallpaper, not this app's image.

## Uninstall

Quit the app, delete the cloned folder, then remove the lock file folder:

```sh
rm -rf ~/Library/"Application Support"/DesktopOverlay
```

## Credits

Based on DesktopOverlay by iamrobertorodriguez.
