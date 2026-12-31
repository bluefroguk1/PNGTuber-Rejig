<br />
<div align="center">
  <a href="https://github.com/MudkipWorld/PNGTuber-Remix">
	<img src="https://github.com/MudkipWorld/PNGTuber-Remix/assets/94318023/47bd9ee0-13e3-4ad8-af88-90dd5fa34628" alt="Logo" width="350" height="350">
  </a>

  <h3 align="center">PNGTuber Rejig</h3>

  <p align="center">
	Start PNGTubing in a more interesting and alive way.
	<br />
	<a href="https://mudkipworld.github.io/PNGRemix-Doc/#/"><strong>Explore the docs »</strong></a>
	<br />
	<br />
	&middot;
	<a href="https://github.com/MudkipWorld/PNGTuber-Remix/issues">Report Bug</a>
  </p>
</div>

## About The Project

PNGTuber Rejig is a fork of [PNGTube-Remix](https://github.com/MudkipWorld/PNGTuber-Remix) by MudkipWorld. It installs and keeps its settings separately from Remix.

This is a PNGTube (PuppeTube/ PaperDoll-Tube) software made using Godot! It is still development and in its early stages, but fully usable and you can make your custom models in it!

Main Features:
* You can make rigged models in it.
* Many different ui themes to choose from.
* So many different toggles and options to play with.
* A Layers TreeView to drag items around.
* Model File manager where you can easily reuse and swap model images.
* PSD import support.
* Three object types; Sprites, Appendages and Folders.
* WebSocket support!

### Built With
This project is built using the Godot game engine!

<a href="https://github.com/godotengine/godot">
  <img src="https://github.com/godotengine/godot/raw/master/logo_outlined.svg" alt="Godot Logo" width="150" height="150">
</a>

## Examples
https://github.com/user-attachments/assets/8d10c5e7-b207-4cb4-9dd6-00a2bd14dcfd

## License
This Project is under a Custom License. Please, refer to it for more info <a href="https://github.com/MudkipWorld/PNGTuber-Remix/blob/1.4.x/LICENSE">Official License </a>

## Discord
Please, if you would like a direct contact with me. Join the official discord!
[Official Discord Server](https://discord.gg/un3JBEvYNR)

## Special thanks to
* [General Tekno](https://github.com/GeneralTekno)
* [Guuvita](https://x.com/Guuvita)
* [LeoRson](https://github.com/LeoRson)
* [Godot Game Engine](https://github.com/godotengine/godot)
* [LibUIOHook](https://github.com/kwhat/libuiohook)
* Pixelorama for their PSD import
* vj4 for the Websocket implementation
* Mushie for the Documentation

<br>Note : This used to be a forked of PNGTuber+, credits to Kaiakairos. make sure to support them :D</br>

## Twitch triggers

The Twitch tab makes channel point rewards, bits, subscriptions, follows and raids
change state, show or hide layers, or throw items. Register a free app at
https://dev.twitch.tv/console/apps/create (client type: Public), paste its Client ID
into the tab and press Connect. Channel points and bits need an Affiliate or Partner channel.
The sign-in is stored unencrypted in `twitch.dat` in the app's user folder; Sign out deletes it.

## Stream Deck

See [streamdeck/README.md](streamdeck/README.md).

## Spout2 output to OBS (Windows)

Tick "Send to OBS with Spout2" on the WebSocket tab. In OBS, install the
[Spout2 plugin](https://github.com/Off-World-Live/obs-spout2-plugin), add a "Spout2 Capture" source,
pick "PNGTuber Rejig" and set Composite mode to "Premultiplied Alpha".
The library is [godot-spout](https://github.com/buresu/godot-spout) 2.0.1 (MIT, x86_64 files only).

## Starting with options

For shortcuts and launchers such as [Autostarter](https://github.com/bluefroguk1/Autostarter):

```
--model="C:\Puppets\me.pngRemix" --preview --minimized
```

- `--model=` opens that model instead of the last one. Give the full path.
- `--preview` starts in Preview mode.
- `--minimized` starts minimised. Spout output keeps running; OBS cannot capture a minimised window.
