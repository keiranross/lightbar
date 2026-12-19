<p align="center">
  <img src=".github/lightbar-header.svg" alt="Lightbar" width="100%">
</p>

<p align="center">
  <b>Emergency lights and siren in stages for GTA VI.</b><br>
  Tap the siren button once for lights only, again for the siren, and a third time for off.
</p>

<p align="center">
  <a href="https://github.com/keiranross/lightbar/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/keiranross/lightbar?style=flat-square&color=2b3240&label=release"></a>
  <img alt="GTA VI 1.0.2.1" src="https://img.shields.io/badge/GTA%20VI-1.0.2.1-E81B2C?style=flat-square">
  <img alt="Built for VISE" src="https://img.shields.io/badge/built%20for-VISE-2160F0?style=flat-square">
  <img alt="One Luau script" src="https://img.shields.io/badge/Luau-one%20script-2b3240?style=flat-square">
  <img alt="Controller and keyboard" src="https://img.shields.io/badge/controller%20%2B%20keyboard-yes-2b3240?style=flat-square">
  <img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-2b3240?style=flat-square">
</p>

---

In GTA VI the siren button switches an emergency vehicle's lights and siren
on together. Lightbar splits them into stages, so you can run with lights only and
bring the siren in when you need it. It's a single Luau script for
[VISE](https://github.com/letilav0/VISE), and it uses the game's own siren
button, so it works the same on a controller and on the keyboard. It also stops
the siren blip you get from pushing the left stick up, keeps the lights on with
the siren off while you're parked, gives you an airhorn on the held horn button,
can switch the siren with your speed, and adds white takedown and alley lights
for stops at night.

<table>
  <tr>
    <th width="33%">1st tap</th>
    <th width="33%">2nd tap</th>
    <th width="33%">3rd tap</th>
  </tr>
  <tr>
    <td><img src=".github/stage-1.svg" alt="Light bar lit red and blue, speaker muted" width="100%"></td>
    <td><img src=".github/stage-2.svg" alt="Light bar lit red and blue, speaker sounding" width="100%"></td>
    <td><img src=".github/stage-3.svg" alt="Light bar dark, speaker muted" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><b>Lights only</b><br>the siren stays silent</td>
    <td align="center"><b>Lights and siren</b><br>the lights stay on</td>
    <td align="center"><b>Off</b><br>both switch off</td>
  </tr>
</table>

## Install

You need GTA VI **1.0.2.1** on PC and **[VISE](https://github.com/letilav0/VISE)**.

1. Install VISE into your game folder by following its README. The
   [latest release](https://github.com/letilav0/VISE/releases/latest) has
   everything Lightbar needs.
2. Download `lightbar.luau` from the
   [latest release](https://github.com/keiranross/lightbar/releases/latest)
   and copy it into the `scripts` folder VISE loads Luau scripts from.
3. Start the game.

> [!NOTE]
> The first time you install it, start the game after copying the file in.
> Copied into a game that's already running, Lightbar waits for the next start
> and writes one line to `vise.log` saying so. After that first start, updates
> work like any VISE script: copy the new file over the old one and VISE
> reloads it at once.

To remove it, close the game and delete `lightbar.luau`.

## Use

Get in an emergency vehicle as the driver and tap the button you already use for the
siren.

| Tap | Lights | Siren |
|---|---|---|
| 1st | On | Off |
| 2nd | On | On |
| 3rd | Off | Off |

**Lights off without the siren:** from lights only, tap the siren button twice
quickly (within 0.4 seconds). The lights go off and the siren never sounds.
On a keyboard you can also press **O** to switch the lights off from any stage.

- **Any emergency vehicle:** police cars and anything else the game counts as
  an emergency vehicle, such as ambulances and fire trucks, as long as you're
  driving it. You can limit it to police vehicles in the [settings](#settings).
- **No stick blip:** in the game, pushing the left stick up while you drive
  blips the siren. Lightbar stops that, so the siren only sounds when you
  bring it in. Pushing the stick down still reaches the game (in an emergency
  vehicle that's its horn), except while your lights are on with the
  [airhorn](#airhorn). You can have the blip back in the [settings](#settings).

> [!NOTE]
> Stopping the stick blip isn't perfect. Very rarely a quick push still gets a
> short blip out, when the stick reaches the game before Lightbar sees it.
- **Controller or keyboard:** Lightbar never reads the button itself. The game
  reads it, as it always does, and Lightbar acts on what the lights do. The
  keyboard reaches the game through VISE's mouse-and-keyboard plugin.
- **The siren waits a moment:** so a quick double tap can switch the lights
  off, the siren sounds 0.4 seconds after the second tap rather than at once.
  Set `quick_off` to `0` in the [settings](#settings) to have it sound at once
  (and no double tap).
- **Getting out:** with lights only, Lightbar leaves the lights as they are,
  still silent. With everything off, the car gets its normal siren back for whoever drives it
  next.
- **Already lit:** get into a car whose lights are already on and Lightbar
  picks up from the stage it's in.
- **The game switching them off:** when the lights go off without a press of
  the siren button (the car ends up in water, say), Lightbar takes that as off,
  not as a tap, so it never brings the siren in by itself.

### Park mode

Stop with your lights on and switch the engine off, or get out and leave the
car standing, and the lights stay on while the siren goes quiet. (Not when the
engine dies by itself, in a crash, or the car is in water.) Drive off and
it's back as you left it, the siren too if it was on. Tap the siren button while
parked and Lightbar does what the tap says. On foot, **O** switches the lights
of your parked car off. Set `park_mode` to `false` to turn it off.

### Airhorn

In an emergency vehicle the siren button is the horn button: a tap is the
siren, and the game keeps the horn itself on the left stick (push it down).
With your lights on, **hold** the horn button (on the keyboard, your horn key)
and Lightbar sounds that same horn, the game's own emergency-vehicle horn, for
as long as you hold it. A quick tap still moves the siren stage on. While your
lights are on the horn is on the button, so pushes of the stick down are held
back then (they still reach the game with the lights off). Set `airhorn` to
`false` to turn it off.

### Auto siren

Off by default. Set `auto_siren` to `true` and, with the siren on, it goes
quiet by itself when you slow down below `auto_siren_off_mph` (15 mph) and
sounds again above `auto_siren_on_mph` (25 mph). The lights stay on.

### Floodlights

White lights for stops at night: takedown lights ahead of the car and alley
lights to both sides. Switch them on and off with a quick **double flick of the
left stick down** while you drive, or with **Y** on the keyboard, also on foot
next to your car. They stay on when you get out, and go off when you walk more
than 100 m away or drive another emergency vehicle. With your lights off, the
two flicks also reach the game, which sounds two short horn notes; with your
lights on they're silent. Set `floodlights` to `false` to turn them off.

## Settings

The settings are at the top of `lightbar.luau`. Open it in a text editor, set a
value and save. VISE reloads the script at once, even
while the game is running.

```lua
local SETTINGS = {
	stick_blip = false,
	lights_only = true,
	police_only = false,
	quick_off = 0.4,
	off_key = "O",
	keep_lightbar = true,
	park_mode = true,
	airhorn = true,
	auto_siren = false,
	auto_siren_off_mph = 15,
	auto_siren_on_mph = 25,
	floodlights = true,
	floodlight_key = "Y",
	floodlight_brightness = 1.0,
}
```

| Setting | Default | What it does |
|---|---|---|
| `stick_blip` | `false` | `false`: pushing the left stick up while you drive does nothing to the siren. `true`: the game's blip, as without Lightbar. |
| `lights_only` | `true` | `true`: the three stages above. `false`: the siren button works as in the game, lights and siren together and then off. `stick_blip` still applies. |
| `police_only` | `false` | `false`: every emergency vehicle. `true`: police vehicles only; ambulances, fire trucks and the rest keep the game's siren. |
| `quick_off` | `0.4` | Seconds for the quick double tap: from lights only, two taps within this time switch the lights off with no siren. The siren waits this long after a tap before it sounds. `0`: no double tap, the siren sounds at once. Up to `3`. |
| `off_key` | `"O"` | A keyboard key that switches the lights and siren off at once, from any stage. `""` for none. O isn't used by the game's default mouse-and-keyboard keys; pick another if yours use it. |
| `park_mode` | `true` | `true`: stopped with the lights on and the engine off, or left standing when you get out, the lights stay on and the siren goes quiet until you drive off. `false`: no park mode. |
| `airhorn` | `true` | `true`: with the lights on, holding the horn button sounds the game's emergency-vehicle horn. `false`: holding the button does what the game does. |
| `auto_siren` | `false` | `true`: the siren goes quiet below `auto_siren_off_mph` and sounds again above `auto_siren_on_mph`; the lights stay on. |
| `auto_siren_off_mph` | `15` | Speed in mph below which the auto siren goes quiet. |
| `auto_siren_on_mph` | `25` | Speed in mph above which it sounds again. Must be more than `auto_siren_off_mph`. |
| `floodlights` | `true` | `true`: a double flick of the left stick down (or `floodlight_key`) switches the takedown and alley lights on and off. `false`: no floodlights. |
| `floodlight_key` | `"Y"` | The keyboard key for the floodlights. `""` for none. |
| `floodlight_brightness` | `1.0` | How bright the floodlights are: `0.5` half, `2` twice as bright (`0.1` to `4`). |
| `keep_lightbar` | `true` | `true`: the emergency vehicle you drive can't have pieces broken off it in a crash, so the light bar stays on (bumpers and other loose pieces stay on too; the car still dents). `false`: the game's own breaking. Needs VISE **v0.9.0** or newer (`VISE::_SET_ENTITY_CAN_BREAK`); with an older VISE this setting does nothing. |

A value of the wrong kind falls back to the default, and `vise.log` says so.

## With other scripts

Scripts that check whether a car's lights are on (`IS_VEHICLE_SIREN_ON`) see
lights only as on and the third tap as off. At the second tap the game switches
the lights off for a moment before Lightbar puts them back on. VISE runs scripts
in file-name order, so scripts named after `lightbar.luau` never see that. If
you rename it, keep the name early in the alphabet.

## In `vise.log`

Lightbar writes one line when you get in or out of an emergency vehicle and one line
for each stage:

```
lightbar: driving an emergency vehicle: off
lightbar: stage 1, lights only (tap 1)
lightbar: stage 2, lights and siren (tap 2)
lightbar: stage 0, off (tap 3)
lightbar: stage 0, off (quick double tap, no siren)
lightbar: stage 0, off (off key)
lightbar: out of the emergency vehicle: off
lightbar: park mode: lights stay on, siren off (you got out)
lightbar: park mode off (driving off)
lightbar: airhorn on (horn held, lights on)
lightbar: airhorn off (horn let go)
lightbar: auto siren: quiet at 11 mph (lights stay on)
lightbar: floodlights on (double flick down)
```

For the first few stick pushes after it loads, it also writes a line:

```
lightbar: stick up (up-only read 1.00): held back from the siren
lightbar: stick down (down-only read 0.98): let through to the game
```

## How it works

The game's siren button only switches the lights between off and on. The
siren's sound is a separate setting on the car that can be muted. So Lightbar:

1. mutes your vehicle while its lights are off, so the next tap brings the
   lights on silently;
2. at the second tap, when the game switches the lights off, unmutes the car
   and switches the lights straight back on, now with the siren;
3. leaves the third tap's "off" alone and mutes the car again, ready for the
   next tap.

The stick blip is a sound of its own, apart from the siren stages: the game
plays it while it reads the left stick pushed up. With `stick_blip` off,
Lightbar keeps the stick's up/down switched off the whole time you drive, the
way the game's own scripts block a control, so the game reads the stick as
centred. Waiting to see a push first doesn't work: scripts don't run on every
frame, and the game hears the frames in between. Lightbar watches the
stick's separate down-only input, and while that shows a push down it lets the
stick through, so pushes down still reach the game. When the stick's up-only
input shows a push up, Lightbar also debounces the stick: the game then
ignores it on every frame until you let go, including frames where no script
runs. The one gap is the start of a push: a quick flick can reach the game in a
frame before Lightbar's next look at the stick, and then the blip sounds.

<details>
<summary>Natives it calls</summary>

All of these are in VISE's native table for 1.0.2.1:

| Native | What for |
|---|---|
| `PLAYER::PLAYER_PED_ID` | You |
| `PED::GET_VEHICLE_PED_IS_USING` | The car you're in |
| `VEHICLE::GET_PED_IN_VEHICLE_SEAT` | Whether you're driving it |
| `VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE` | Police vehicles |
| `VEHICLE::GET_VEHICLE_CLASS` | Emergency vehicles (class 18) |
| `VEHICLE::IS_VEHICLE_SIREN_ON` | Whether the lights are on |
| `VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON` | Whether the siren is sounding |
| `VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS` | Muting and unmuting the siren |
| `VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS` | Switching the lights back on at the second tap |
| `PAD::GET_CONTROL_NORMAL` | Whether the left stick is pushed up or down |
| `PAD::DISABLE_CONTROL_ACTION` | Keeping the stick's up/down away from the siren |
| `PAD::_DEBOUNCE_CONTROL_ACTION` | Holding a push up away from the siren until you let go |
| `PAD::SET_CONTROL_VALUE_NEXT_FRAME` | The airhorn: the stick down for the game's horn |
| `VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING` | Park mode: whether the engine is off |
| `ENTITY::GET_ENTITY_SPEED` | Park mode and the auto siren: how fast the car goes |
| `ENTITY::GET_ENTITY_COORDS` | Floodlights: how far you are from the car |
| `ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS` | Floodlights: where the lights go around the car |
| `GRAPHICS::DRAW_LIGHT_WITH_RANGE` | Floodlights: the lights themselves, every frame |

And one that VISE adds, for `keep_lightbar`:

| Native | What for |
|---|---|
| `VISE::_SET_ENTITY_CAN_BREAK` | Stopping the car and the parts fitted to it from breaking |

</details>

## License

Lightbar is free software under the [GNU General Public License v3.0](LICENSE).
