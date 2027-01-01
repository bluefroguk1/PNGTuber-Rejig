<div align="center">
  <h3 align="center">PNGTuber Rejig</h3>

  <p align="center">
    Start PNGTubing in a more interesting and alive way.
    <br />
    <a href="https://github.com/bluefroguk1/PNGTuber-Rejig/releases/tag/nightly"><strong>Download the nightly build »</strong></a>
    <br />
    <a href="https://mudkipworld.github.io/PNGRemix-Doc/#/">Remix docs</a>
  </p>
</div>

## About The Project

PNGTuber Rejig is a fork of [PNGTube-Remix](https://github.com/MudkipWorld/PNGTuber-Remix) by MudkipWorld. This fork has used AI coding tools to tweak PNGTube Remix for my personal needs. Please go and support MudkipWorld and their fantastic work.

## What's different

Compared with the Remix code it was forked from, Rejig has these changes.

**Face tracking**
* The Windows build includes OpenSeeFace. The app can start it hidden when a model uses face tracking, and stops it on close.
* A Face tracking tab picks the camera, frame rate and quality, recentres the head and saves the UDP port.
* A preview shows the face points the tracker sees. It is not a camera picture.
* Mouth, brow and pupil values are now read correctly from the tracker.

**Streaming**
* Spout2 output to OBS, with a transparent background (Windows).
* A Stream Deck plugin.
* Twitch channel points, bits, subscriptions, follows and raids can change state, show or hide layers, or throw items.
* New remote control commands for status, muting the mic and face tracking.
* Web pages are refused by the remote control unless you allow them.
* Command-line options to open a model, start in Preview mode and start minimised.

**Saving and editing**
* Files > Open Recent lists the last ten models.
* Rejig asks before you lose unsaved changes, writes files more safely and keeps the last five backups.
* Fixes for duplicating layers, undo and redo, hotkeys, cycles and PSD import.

**Other**
* Rejig has a Windows installer and update checker.
  
## Install and update

On Windows, run `PNGTuber-Rejig-setup.exe` from the [nightly release](https://github.com/bluefroguk1/PNGTuber-Rejig/releases/tag/nightly), or unzip the zip anywhere. The installer is not signed, so Windows SmartScreen may warn you.

About > Check for Updates tells you when a different build is out. An installed copy can then download it, check it against the checksum GitHub publishes, install it and reopen. From the zip it opens the download page. Your settings stay.

## Twitch triggers

Register a free app at https://dev.twitch.tv/console/apps/create (client type: Public), paste its Client ID into the Twitch tab and press Connect. Channel points and bits need an Affiliate or Partner channel.

The sign-in is stored unencrypted in `twitch.dat` in the app's user folder. Sign out deletes it.

## Stream Deck

See [streamdeck/README.md](streamdeck/README.md).

## Spout2 output to OBS (Windows)

1. Tick "Send to OBS with Spout2" on the WebSocket tab.
2. In OBS, install the [Spout2 plugin](https://github.com/Off-World-Live/obs-spout2-plugin) and add a "Spout2 Capture" source.
3. Pick "PNGTuber Rejig" and set Composite mode to "Premultiplied Alpha".

Rejig uses [godot-spout](https://github.com/buresu/godot-spout) 2.0.1 (MIT, x86_64 files only).

## Starting with options

For shortcuts and launchers such as [Autostarter](https://github.com/bluefroguk1/Autostarter):

```
--model="C:\Puppets\me.pngRemix" --preview --minimized
```

- `--model=` opens that model instead of the last one. Give the full path.
- `--preview` starts in Preview mode with a transparent background.
- `--minimized` starts maximised, then minimises. Spout output keeps running, but OBS cannot capture a minimised window.

## Built With

The [Godot game engine](https://github.com/godotengine/godot).

## License

This project is under MudkipWorld's custom license. See [LICENSE](LICENSE).

## Special thanks to

* [MudkipWorld](https://github.com/MudkipWorld), creator of PNGTube-Remix
* [General Tekno](https://github.com/GeneralTekno)
* [Guuvita](https://x.com/Guuvita)
* [LeoRson](https://github.com/LeoRson)
* [Godot Game Engine](https://github.com/godotengine/godot)
* [LibUIOHook](https://github.com/kwhat/libuiohook)
* Pixelorama for their PSD import
* vj4 for the Websocket implementation
* Mushie for the Documentation

Note: This used to be a fork of PNGTuber+, credits to Kaiakairos. Make sure to support them :D
