# PC test queue

Paste everything in the block below into Claude Code on the PC.

```text
Test only: do not change, commit or push any project code.

Setup:
- Use branch dev of https://github.com/bluefroguk1/PNGTuber-Remix.git, cloned into its own new folder. If that branch isn't there, stop and tell me. Never push or post to MudkipWorld/PNGTuber-Remix.
- Leave my installed official release alone: don't move, replace or uninstall it.
- Use Godot 4.7.x. Ask me before installing Godot or downloading its export templates.
- Use only copies of models (the DemoModels folder has some), never my originals. Several tests damage files on purpose.
- The dev version keeps its settings, autosaves and Backups in %APPDATA%\Godot\app_userdata\PNGTuber-Remix Dev.
- Guide me through any step you can't do yourself.

"Should" is correct behaviour. "Suspected" is the bug we think is there, so seeing it confirms a finding. For each test record pass (does what it should), fail, or not run, plus what you saw and any console errors. If a test can't be done, note why and move on. Do them in order, so the most important come first.

SIDE BY SIDE WITH THE OFFICIAL RELEASE
1. Separate files. Close both apps. Record the size and modified time of every file in the official release's folder. Export the "Windows Desktop" preset from dev as a release build to build/windows/PNGTuber-Remix-Dev.exe. Run it alone, change a setting and close it. Should: nothing in the official folder changes, and the dev files appear in the AppData folder above.
2. Both open. Run both at once and start the WebSocket server in each. Should: the dev title bar says "PNGTuber-Remix Dev", the ports are 9321 (official) and 9322 (dev), and both servers start.
3. Closing. Close the dev build normally and check Event Viewer for an application crash. Should: none.

Use the exported dev build for everything below, unless a test needs the Godot editor.

LOSING WORK
4. Damaged model. Copy a demo model and cut the copy to half its size. Open a good model, then the damaged one. Note the file size, press Ctrl+S, check again. Should: an error, and the file left alone. Suspected: the scene empties and the file shrinks to a few KB.
5. Deleted images. Use a model copy with four or more images. Turn on "save unused images". In the file manager select two neighbouring images, delete them together, and save. Check the size of the project and its _backup file, then reopen. Should: the rest is intact. Suspected: "Project Saved!" appears but both files shrink to almost nothing.
6. Save on Exit. Save a model copy, turn on Save on Exit, rename a layer, close with the window's X, reopen. Should: the rename is kept. Suspected: it is lost.
7. Unsaved work. Import an image without saving, set autosave to its shortest interval and wait. Look in autosaves, then try File > Open. In a second unsaved project use the File menu's reload, then press Ctrl+S. Should: the autosave can be opened, and saving works. Suspected: autosaves have random names with no extension and Open hides them; Ctrl+S says "Save Failed!".
8. Group dropped into itself. Put sprite B in folder A, drag A onto B, save, reopen. Should: the drop is refused. Suspected: both vanish.
9. States after reload. In a three-state model, add a sprite in state 1 and move it off centre. Go straight to state 3 without opening state 2, and hide it. Save, close, reopen. Should: each state is unchanged. Suspected: state 2 hides the sprite and state 3 shows it at the centre.
10. PNGTuber Plus file (skip without a .save file). Note a copy's size, send {"event":"load_model","file_path":"<path>"} over the WebSocket, then press Ctrl+S. Should: an error, and the file unchanged. Suspected: it replies success, the old model stays on screen, and the file changes.
11. Old project (skip without one). Open a copy of a very old .pngRemix that contains a GIF. Should: it loads fully. Suspected: loading stops partway with an argument error.

HOTKEYS AND CYCLES
12. Hotkeys. Give two states different hotkeys. Press each with the app focused, then with another app focused. Should: the state switches every time. Suspected: hotkeys do nothing.
13. Show/hide keys. Give a sprite a show/hide key, duplicate it, press the key. Remove the key from the original, save, reopen, press it again. Should: both toggle, and a removed key stays removed. Suspected: only the original toggles, and the removed key works again. If test 12 fails, this may not be testable.
14. Cycles. Create two cycles that share a sprite, delete the first, then use the second forwards and backwards. Should: it still works.
15. Empty cycle. Make a cycle with one sprite and a forward key, delete the sprite, press the key. Should: nothing happens. Suspected: a crash or stack overflow. If hotkeys don't work, note this as not run.
16. Cycle set to None. With three cycles and Cycle 1 selected, set a sprite's cycle to None. Should: it leaves the cycle. Suspected: it joins Cycle 3.

EDITOR
17. PSD rig. Import a PSD, rig it, add a second state and switch to it. Should: the rig stays intact.
18. Layer order. Drag a layer down two places within the same parent, check, save, reload, check again. Repeat the drag and undo it. Should: it lands where dropped and undo restores it. Suspected: it lands one place too low.
19. Mouth overlap. Give states 1 and 2 different talking mouths, with blinking off. Switch while silent and while talking. Should: only one mouth shows.
20. Max FPS. Choose 12, 15 and 24 in turn and check the real frame rate. Should: it matches. Suspected: you get 10, 12 and 15.
21. Bounce delay. Set One Bounce with a long delay, then speak in short bursts within it. Should: no new bounce until the delay ends.
22. Float away. Set the silent state's gravity very low and stay silent for a few minutes. Should: the avatar stays on screen.
23. Settings dropdowns. Open every one and pick a different value. Should: all respond.
24. Image import. Import cat.gif, the same file renamed CAT.GIF, and a simple .svg. Should: all work. Suspected: only cat.gif does.
25. Mesh. Make a mesh with three layers, bend one, then generate it again with a different point count. Should: fresh, flat layers. Suspected: one old layer stays.
26. Follow eye. Ctrl-select states 1 and 2 and change "follow eye". Should: both change. Suspected: state 2 keeps the old choice.
27. Arrow keys. Select a sprite, then press arrow keys in the layers list. Should: only the selection moves. Suspected: the sprite's position and offset change.
28. Snap position (needs a controller). Turn it on with controller follow and push the stick up. Should: it moves up. Suspected: no vertical movement.
29. Export images from a model with normal maps. Should: the normal maps are exported too. Suspected: they are missing.
30. Rolling effect. Move Roll Size. Should: the bands change. Suspected: the colour split changes instead.
31. Microphone names. Rename a microphone in Windows to include é, restart the app, select it, restart again. Should: the name is correct and remembered.

NETWORK
32. Turn on the WebSocket server and face tracking, then run netstat -ano and find ports 9322 and 11573. Record the local address of each. Should: 127.0.0.1. Suspected: 0.0.0.0 or [::].

TWO MONITORS (skip with one)
33. Maximise the app on the second monitor, close and reopen. Should: it opens on the same monitor.
34. Load PickleModelFollowMouse, choose All Screens and move the mouse slowly across both. Repeat with each screen selected. Should: it follows everywhere on the chosen screens. Suspected: on All Screens it stops at the main monitor's edge.

PERFORMANCE
35. CPU. In Preview at 60 fps, record average CPU over 60 seconds with PickleModel, then PickleModelFollowMouse, then with a game and OBS running. Suspected: PickleModel uses clearly more, although it has no mouse-follow movement.
36. Outline. With PickleModel at 1280x720 and then full screen, record fps and GPU use with no effect, then with the outline at sizes 1 and 20. Suspected: size 20 uses far more GPU and may drop below 60 fps.
37. Large models. Import 30 different 2048px PNGs, then time the freeze on save and on reopening. My Mac took 10.8 s to save and 2.9 s to load.

LAST, OPTIONAL
38. Godot 4.8. Only if I agree to install it: open a separate copy of the project in 4.8, load a demo, import a GIF, move a mesh, use the microphone and export a Windows build. Should: no library load errors or crashes. Never open the main dev folder in 4.8.

Finish with a table of test number, result and evidence, which I can paste back to Claude on my Mac.
```
