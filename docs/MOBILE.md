# Burrow Wars on Android phones

Branch `a1-mobile` (2026-12-14). The same game, the same rules and the same online play as the
desktop build; a phone gets on-screen controls, phone-friendly defaults and an Android export.

![HUD with the on-screen controls, two fingers down](shots/mobile_hud_fingers.png)

## Playing on a phone

- **Hold it sideways.** The game runs in landscape (either way up).
- **Left thumb: move.** Put your thumb down anywhere on the lower-left of the screen and a stick
  appears under it; push it to walk. Push it **all the way forward** to the rim to sprint (the
  knob turns yellow); ease off and you walk. A faint ring over the class card shows where it lives.
- **Right thumb: look.** Drag anywhere on the right half to turn the camera.
- **DIG and PLACE** are the big buttons bottom right. Hold one to keep digging or placing, and
  slide your thumb while holding it to aim at the same time.
- **JUMP, DASH, USE, GEAR, SKILL, SKILL 2** sit around them. DASH also climbs down ladders and
  sinks in water (like a controller's B).
- **Top left:** MENU (pause), SHOP (Workshop), PACK, PING (hold and slide to pick a ping),
  DROP (drop cheese), CAM (camera view); under them EMOTE (hold and slide for the emote wheel, tap
  for your last emote) and PATHS (gizmo paths on / off). START appears there in the lobby for the host.
- **Pockets:** PREV and NEXT beside the pocket row step through the pockets (NEXT also flips an
  open ping wheel to emotes, like RB); `<` and `>` above them flip through the pocket in hand.
  You can also tap a pocket card to pick it, and tap it again (or its tabs) to flip it.
- Every controller button has an on-screen button (the test checks `Inputs.PAD` against the list).
- **Menus** are plain taps; sliders drag. The phone's **Back** button or gesture works like Esc
  (pause, close a menu).
- Prompts on screen name the on-screen buttons ("[SHOP] Open Workshop", "[PLACE] Deploy Team").
- Plug in or pair a controller and it takes over (prompts switch to controller buttons, the
  on-screen controls hide); touch the screen again to get them back.

Settings (**MENU > Controls > Touch screen**): **On-screen controls** Auto / On / Off (Auto: on
when the last thing you touched was the screen) and **Touch look speed**.

## Phone defaults

On a phone the first run uses the Potato graphics level, 75% 3D render scale, a 60 fps cap
and full screen (`Config.MOBILE_DEFAULTS`). Anything changed in Settings is kept as
usual. The screen stays awake during play.

## How it works (for developers)

- `scripts/ui/touch_controls.gd` (`TouchControls`), a child of the HUD root, shown by
  `Hud._sync_touch()` only in play (hidden under every menu, dialog and the results screen, which
  releases everything held). It reads `InputEventScreenTouch` / `ScreenDrag` in `_input`, one
  record per finger, so a stick, a look finger and a held button all work together.
- It never calls gameplay code. Buttons press the game's own input actions by parsing an
  `InputEventAction` (so `Input.is_action_pressed` and event handlers both see them); the stick
  uses `Input.action_press(move_*, strength)`; look drags go to `Inputs.add_touch_look()`, and
  `PlayerController._stick_look` turns them into yaw / pitch (`touch_sensitivity`). Everything
  downstream is the code a keyboard or controller already drives.
- `TouchControls.BUTTONS` is the layout: id, actions, label, corner, offset, radius, and whether a
  drag on it looks (`dig`, `place`) or steers the ping wheel (`ping`). The HUD's own cards keep their
  places; the buttons sit around them. `safe_inset()` keeps them out of notches.
- `Hud.pocket_at(point)` maps a tap to `pocket_N` / `pocket_flip_*`.
- `Inputs`: `using_touch`, `touch_on()` (the setting, or auto), `set_touch_prompts(on)` for tests
  and shots, `aim_live()` (the crosshair is live: mouse captured, a controller, or touch),
  `TOUCH_LABELS` for prompts. Mouse events Godot emulates from touch are ignored, so they don't
  switch prompts to the keyboard or turn the camera twice. Android Back is turned into an Esc press.
- Sprint on touch: `TouchControls.sprinting(move)` (the stick at `SPRINT_PUSH`, 0.92, forward);
  `PlayerController` uses it instead of the Auto-Sprint / toggle rules while touch is on.
- `Config.is_mobile()` is `OS.has_feature("mobile")`; `Config.get_value` falls back to
  `MOBILE_DEFAULTS` before `DEFAULTS` on a phone.
- Test: `test_touch_controls` (stick strength and dead zone, a held button, two fingers at once,
  look drags, release on hide, no overlapping buttons, prompt names).
- Screenshots at phone size: `OUT=dir W=2400 H=1080 xvfb-run -a -s "-screen 0 2400x1080x24"
  godot --rendering-driver opengl3 --path . res://tests/dev/touch_shot.tscn` (menu, HUD, HUD with
  two fingers down, pause).

## Building the APK

Preset **Android** in `export_presets.cfg` -> `build/BurrowWars.apk`: arm64-v8a, package
`com.burrowwars.game`, landscape (`display/window/handheld/orientation=4`, sensor landscape),
immersive, Internet and Wi-Fi permissions (online play and LAN discovery), no Gradle build.
The renderer is Compatibility (OpenGL ES 3), as on the web.

You need, once:
1. The Godot 4.7.2 export templates (they include `android_debug.apk` / `android_release.apk`).
2. Java 17+ and the Android SDK's `build-tools` (`apksigner`, `zipalign`) and `platform-tools`
   (`adb`). On Debian/Ubuntu `apt install apksigner zipalign adb openjdk-21-jdk-headless` is
   enough; point **Editor Settings > Export > Android > Android SDK Path** at a folder holding
   `build-tools/<version>/` and `platform-tools/`.
3. A keystore. Debug builds use Godot's debug keystore (Editor Settings > Export > Android >
   Debug Keystore). For the Play Store make a release keystore and fill the preset's
   **Keystore > Release** fields (keep it out of git).

Then:

```bash
godot --headless --path . --export-debug "Android" build/BurrowWars.apk
```

Install on a phone with USB debugging on: `adb install -r build/BurrowWars.apk`, or copy the file
to the phone and open it (allow installs from that app). For the Play Store use
`--export-release` with the release keystore; Google Play wants an AAB, which needs the Gradle
build (`gradle_build/use_gradle_build=true` and `gradle_build/export_format=1`) and the full SDK.

## Known limits

- **Not yet tried on a real phone.** Built and signed here; tested headless and in phone-sized
  renders only.
- **Map build time.** A map takes about 23 s to build on a desktop; expect longer on a phone. The
  diorama loading screen covers it.
- **Free camera** (spectate / admin) can't be steered by touch yet.
- **Text fields** (server address, player name, map name) use the phone's keyboard, untested.
- No vibration on phones yet (controller rumble only).
