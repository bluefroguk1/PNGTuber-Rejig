# PC test queue

Paste everything in the block below into Claude Code on the PC.

```text
Test only: do not change, commit or push any project code.

Setup:
- Use branch dev of https://github.com/bluefroguk1/PNGTuber-Remix.git, cloned into its own new folder. If that branch isn't there, stop and tell me. Never push or post to MudkipWorld/PNGTuber-Remix.
- Leave my installed official release alone: don't move, replace or uninstall it.
- Run the project in Godot 4.7.x. If Godot is missing, ask me before installing it.
- Work on copies of models (the DemoModels folder has some), never my originals. Several of these tests save files.
- Guide me through any step you can't do yourself.

For each test, record pass, fail or not run, plus any console errors. If one can't be done, note why and move on.

1. Hotkeys. Give two states different hotkeys. Press each with the app focused, then with another app focused. Expected: the state switches every time. Suspected: hotkeys do nothing, because global_input.gd never adds its GlobalInput node to the scene.
2. PSD rig. Import a PSD, rig it, add a second state and switch to it. Expected: the rig stays intact.
3. Layer order. Drag a layer down two places within the same parent, check its position, save, reload and check again. Then repeat the drag and undo it. Expected: it lands where dropped, survives the reload, and undo restores it.
4. Mouth overlap. Give state 1 a talking mouth and state 2 a different one, with blinking off. Switch states while silent and while talking. Expected: only one mouth shows.
5. Max FPS. In settings choose 12, 15 and 24 in turn, and check the actual frame rate. Expected: it matches the choice. Suspected: you get 10, 12 and 15.
6. Bounce delay. Set the bounce to One Bounce with a long delay, then speak in short bursts within that delay. Expected: no new bounce until the delay ends.
7. Cycles. Create two cycles that share a sprite, delete the first, then use the second forwards and backwards. Expected: it still works, with no errors or freeze.
8. Save on Exit. Turn it on, change a copied model, close the app and reopen the model. Expected: the change was saved.
9. Float away. Set the silent state's gravity very low and leave the avatar silent for a few minutes. Expected: it stays on screen.
10. Settings dropdowns. Open every dropdown in settings and pick a different value. Expected: all of them respond.
11. Second monitor only: maximise the app on it, close and reopen. Expected: it opens on the same monitor.
12. Second monitor only: with tracking on All Screens, move the mouse across both. Expected: the avatar follows on both.
13. Side by side. Close both apps. In the official release's folder, note the size and modified time of every file, including Preferences.pRDat. Export the "Windows Desktop" preset from the dev branch to build/windows/PNGTuber-Remix-Dev.exe (ask me before downloading export templates). Run the dev build on its own, change a setting and close it. Expected: nothing in the official folder has changed, and the dev files are in %APPDATA%\Godot\app_userdata\PNGTuber-Remix Dev.
14. Both open together. Run the official release and the dev build at once, and start the WebSocket server in each. Expected: the dev title bar says "PNGTuber-Remix Dev", the ports are 9321 (official) and 9322 (dev), and both servers start.
15. Closing. Close the dev build normally, then check Windows Event Viewer for an application crash. Expected: none. In headless runs on my Mac, both 1.4.x and dev abort on exit.

Finish with a table of test number, result and evidence, which I can paste back to Claude on my Mac.
```
