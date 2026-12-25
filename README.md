# TuneGlance

A music player widget for the KDE Plasma 6 panel, with an animated popup.

<img src="screenshots/TuneGlance.png" alt="TuneGlance screenshot" width="300">

## Features

- Song title, artist and album cover in the panel, with scrolling for long titles
- Fits its width to the song, up to a limit you choose
- Popup with a large cover, seek bar, playback buttons and volume
- Follows whichever player is active, or only the one you pick
- Middle-click to play or pause, and scroll to change the volume
- Can take its colors from the album cover
- Can hide itself when nothing is playing

## Privacy

Some players only provide a small cover image. **High-resolution artwork** is on by default: it sends the song's title and artist to Apple's iTunes search to find a sharper cover. You can turn it off in the widget's settings.

## Requirements

- KDE Plasma 6
- `pactl` (package `libpulse` on Arch) to change an app's volume in Plasma's mixer

TuneGlance uses one of Plasma's private components, so a new Plasma release may occasionally break it.

## Install

```sh
git clone https://github.com/NulaDev/TuneGlance.git
cd TuneGlance
kpackagetool6 --type Plasma/Applet --install package
```

Then right-click your panel, choose **Add or Manage Widgets…**, and search for **TuneGlance**.

To update, run `git pull`, then the same command with `--upgrade` instead of `--install`, and log out and back in.

To remove it:

```sh
kpackagetool6 --type Plasma/Applet --remove org.glance.tuneglance
```

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
