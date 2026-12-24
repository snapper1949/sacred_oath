# Sacred Oath — The Fallen Fortress | The Commander (v0.15.1)

An original 32-bit-inspired side-scrolling action prototype, not the final high-end Sacred Oath game.
The playable knight is a fictional French secular crusader with an aged-white and crimson shield.

## Run locally

1. Extract this archive.
2. Open Godot 4 (tested with Godot 4.8).
3. Import/open the included project.godot.
4. Press F5 to run the complete presentation flow. Select New Game to watch or skip the opening and enter Level 01. The previous combat sandbox is arena.tscn, and the standalone level is level.tscn (open either and press F6).

The project uses the compatibility renderer, a 640 x 360 primary viewport (320 x 180 logical world), integer scaling
and nearest-neighbor filtering. No external asset downloads are required.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | A/D or left/right arrows | D-pad / left stick |
| Jump | Space | A / south |
| Quick attack / combo / counter | Tap J or X | Tap X / west |
| Heavy attack | Tap K or C | Tap Y / north |
| Charged quick | Hold J or X ≥0.40s, release | Hold X, release |
| Charged heavy | Hold K or C ≥0.65s, release | Hold Y, release |
| Shield block / timed parry | Hold / tap L or V | B / east |
| Rising / downward strike | W or Up + J / S or Down + J | D-pad/stick up or down + X |
| Restart checkpoint | R | Left stick click |
| Pause | Esc | Start |

Tap quick again during each quick attack to chain up to five hits. Use heavy or charged attacks against shield bearers. Jump or retreat from telegraphed boss power attacks.
Parry ordinary frontal attacks with a fresh guard press, then light attack within the counter window.
Jump + light performs an aerial strike. In Level 01, defeat each encounter to open its gate, jump across the broken bridges, then defeat the commander and reach the flag. In the original combat sandbox, defeat five defenders and reach the flag.

## Included

* 22 transparent animation atlases with 130 total frames (96 x 80 fixed cells, origin 48,68)
* Manifest with frame count, playback FPS and loop metadata
* Player character state logic, combat enemies, arena, HUD, input bindings and respawn
* Original generated fortress background and raw character references (source_art, ignored by Godot)
* Atlas packing tool, using Node.js and ImageMagick for technical cropping and alpha cleanup
* Automated engine smoke test: headless, scripted inputs and assertions

Rebuild atlases (optional; the project already includes packed assets):
`node scripts/pack_sprites.mjs source_art`

Run tests after importing project:
`godot --headless --path . --script res://tests/smoke.gd`

## Limitations and next work

This is the first integration/test arena, not a finished game or a full production-quality asset pack.
Generated frames were thresholded, cropped, normalized and packed; some anatomy, silhouette, sword
continuity and motion need manual key-pose refinement. Enemy AI uses deliberately
simple proximity and timing rules; no full campaign level, pathfinding, sound, or polished VFX.
Combat numbers, timings, movement and stamina remain provisional. No graphical desktop or physical
gamepad was available for manual playtesting in the build environment; the automated checks run
headless. Camera, HUD and joystick mappings require real-device review. The project includes
source so the assets and controller can be iterated independently.

## v0.2 — Idle loop refinement

Eight 96 x 80 frames, 6 FPS (1.33-second loop), constructed from one fixed pose.
Only subtle vertical upper-body breathing (one pixel) and the free end of the cape
(two pixels maximum) move; feet, lower-body registration and horizontal root remain
fixed. First and last frames are identical. The packer rebuilds the idle loop.

## v0.3 — Idle weight transfer

Twelve frames at 8 FPS (1.5 seconds): the knight gently rocks from the rear
foot to the front foot and back, using a maximum two-pixel torso displacement
and a tapered shift through the hips and legs. Boots and root stay fixed.
Retains one-pixel breathing and delayed cape movement. Neutral endpoints match.

## v0.4 — Ankle articulation

Weight transfer now extends through the shins and ankles. At the extremes,
the ankle rows (62–64) shift one pixel with the two-pixel torso sway. The
boot contact rows (65–67) remain pixel-identical throughout the cycle.
The 12-frame, 8 FPS timing and mirrored idle behavior are unchanged.

## v0.5 — Rise and settle

The knight now rises by two pixels at the midpoint of each weight transfer,
then settles back into the bent-knee stance over the front or rear foot.
The vertical deformation tapers from the hips through the knees and ankles
to the fixed sole rows, while the horizontal sway and cape follow-through
remain intact. The animation remains 12 frames at 8 FPS.

## v0.6 — Enemy encounters

* Swordsman: closes distance, telegraphs a quick strike, can be parried.
* Shield bearer: guards frontal light strikes; heavy attacks open a stagger window.
  Every third attack is a guard-breaking blow.
* Archer: stays on a raised platform and fires aimed arrows that collide with the
  environment and can be blocked by the player.
* Five enemies populate the fortress test arena. Clear all five and reach the flag.
* 12 new enemy atlases, four frames per clip, 48 packed frames total. Idle uses a
  stable standing pose. Walk, attack and hit/defeat use original generated key poses.
* Hero art and controller preserved from v0.5.

Repack enemy art: `node scripts/pack_enemies.mjs`

Enemy-specific test: `godot --headless --path . --script res://tests/enemy_smoke.gd`

## v0.7 — Grounded enemy idle loops

Swordsman: 12 frames, 8 FPS, subtle ready-stance weight transfer. Shield bearer: 16 frames, 8 FPS, slower and heavier shift. Archer: 16 frames, 8 FPS, restrained breathing and body sway. Each loop uses one consistent base pose, tapers movement through knees and ankles, preserves the sole rows and has matching endpoints. Enemy instances are phase-offset; the four-frame combat clips and hero are unchanged.

Rebuild: `node scripts/refine_enemy_idle.mjs` (optional `--preview /absolute/path.gif`).


## v0.8 — Level 01: The Fallen Fortress

The main scene is now a 1920x180, six-screen side-scrolling route:
- Outer Ramparts: two melee defenders introduce the gate system.
- Ruined Arcade: mixed melee and elevated archer encounter.
- Inner Battlements: another mixed encounter with higher platforms.
- Commander's Gatehouse: a 12 HP armored commander with a guarded stance,
  longer telegraph, alternating two-damage power strikes and a longer recovery window.

Three gated encounters, three jumpable gaps, three automatic checkpoints.
Checkpoints refill health, and R retries the latest checkpoint; earlier cleared
sections stay clear. R after victory restarts the full level. Checkpoints are
in-memory only (no persistence between launches). The original training
arena is retained, and all previously approved hero and enemy animation
atlases are unchanged. The new commander uses 54-pixel standing sprites and
a 16-frame grounded idle loop.

New original far sunset and midground architecture have differential parallax;
foreground masonry is textured and wind-blown banners and ash are animated.
The environment is a first playable art pass, not a finished level. No audio,
persistent campaign, or manual graphical playtesting yet.

Tests: 
`godot --headless --path . --script res://tests/level_smoke.gd`

The test suite exercises actual jump input across all three gaps and gate
collision, plus checkpoint retry, boss behavior and victory. Encounter kills
are driven by the combat signal path to isolate progression.


## v0.9 — Audio and combat feedback

Original, deterministic sound synthesis (no third-party samples): 20 sound
cues for footsteps, jump, landing, weapon swings, light/heavy impact, shield
block, parry, guard break, taking damage, falling, arrows, gates, checkpoints
and victory. A bounded pool of 12 positional voices keeps repeated combat
sounds controlled. The ambient wind and the 28.8-second D-Dorian-inspired
fortress theme loop at full PCM length. A phase-aligned percussion/bass stem
fades in near the commander and fades out again when leaving or winning.

Successful attacks use local one-to-two frame hitstop (light/heavy),
pixel-scale slash trails, distinct metal and impact bursts, and decaying
camera shake. Music, other enemies, and overall game time do not slow down.
Jump/light inputs pressed during the local freeze are buffered. The hero
and enemy sprite art, level layout, damage, stamina and base movement values
are preserved. A successful hit also has a more pronounced visual reaction.

Additional controls: M (gamepad Back) toggles all audio; F (right stick click)
toggles camera shake. These preferences last for the current scene/session.
The original combat arena remains selectable in the editor.

Audio assets are synthesized rather than recordings; the soundtrack is an
original prototype arrangement, not a historically authenticated score.
Playback is disabled on headless runs, while all resources, cue routing,
mix fades and feedback state are tested. Real-device audition and playtesting
are still needed for mix, sound quality, difficulty and visual tuning.

Regenerate all WAV files with `python scripts/build_audio.py` (NumPy/SciPy).
Feedback test: `godot --headless --path . --script res://tests/feedback_smoke.gd`.

## v0.9.1 — Title update

The project is now named Sacred Oath (formerly CRUX). Window title, gameplay HUD, audio bus names, test labels and project documentation are updated. Level 01 remains titled The Fallen Fortress. All gameplay, audio and approved visual assets are unchanged.


## v0.10 — Game presentation

The main scene is now presentation.tscn. It uses the approved visual direction
with the cleaned 32-bit-inspired title plate at a 640x360 logical canvas;
gameplay now uses the same 640x360 pixel canvas while maintaining its 320x180 logical world framing (see v0.11).
The title's three menu buttons are live (not baked into the plate), with
keyboard/gamepad focus, gold/crimson states and looping theme. Sparse animated
embers complement the static illustrated hero and backdrop.

New Game begins two original cinematic stills with captions, fades and a
gentle camera zoom over nine seconds. Skip or Escape jumps into the level.
This is a storyboard-style cinematic, not a fully articulated video.
Pause with Escape or gamepad Start. Resume, Settings, Retry Checkpoint and
Main Menu are available. Gamepad left-stick click replaces Start as the
checkpoint retry mapping. R remains the keyboard shortcut. Death displays
a retry menu and level completion displays time and defenders cleared.

Settings include music and effects volume, camera shake/reduced-motion
toggle, and basic control notes. Choices are saved locally in user:// on
normal runs; headless tests intentionally do not write user preferences.
The new HUD displays vitality segments, guard meter, section and defender
count without changing the underlying mechanics.

All v0.9.1 audio source assets, level geometry, and tuning are unchanged. The following visual upgrade adds matching high-density gameplay artwork.

Run presentation checks:
`godot --headless --path . --script res://tests/presentation_smoke.gd`

This is an integrated presentation prototype; manual visual/audio and
physical-controller playtesting remains required. Title art has baked logo
and backdrop, live menu controls, and procedural embers; no separate cape
or body animation yet.


## v0.11 — 32-bit-inspired gameplay and stronger sword effects

The primary level now renders at 640x360 (2x original pixel density; camera
zoom 2 preserves a 320x180 world-unit field of view). Hero and all four enemy
classes are recompiled at 192x160 cell density from their original
high-resolution image sources, not enlarged from the legacy atlases.
The 0.5x sprite node scale preserves alignment, proportions, hitboxes and
world-space attack reach. Idle animation uses the same motion curves with
twice the texture-pixel displacement and planted sole rows. All frame
counts, animation timing, physics, health, damage and level layout remain
unchanged. Far/mid landscapes and foreground masonry are recompiled from
their high-resolution sources. The prior 16-bit art and arena remain as
comparison/reference; 32-bit here describes the visual style/density, not
CPU architecture or a literal historical color-depth restriction.

Strong sword ribbons have distinct light, reversed combo, aerial, counter
and heavy variants with tapered crescent geometry, warm edge glow, ivory
cutting edge, moving tip flare, secondary power streak and denser impact
sparks. Geometry is snapped to half-world pixels for the new canvas; hit
detection and attack damage remain unchanged. The presentation HUD and
pause overlays retain their readable world-relative scale.

Rebuild high-density art: 
`node scripts/pack_sprites.mjs source_art --hd`
`node scripts/pack_enemies.mjs --hd`
`node scripts/pack_environment_hd.mjs`

The visual overhaul is an enhanced source-art repack and first VFX pass,
not a fully hand-redrawn sprite set. Final graphical/device playtesting
and artistic motion polish remain required.

Art preview: `node scripts/render_combat_preview.mjs /absolute/path.gif` produces an offline composite using the actual high-density assets and matching illustrative sword ribbons; it is not an engine capture.

## v0.12 — Advanced combat prototype

* Five-hit light chain (1,1,2,1,3 damage). The first three attacks retain
  original timing; the fourth uses the rising slash and the fifth uses
  the stronger downward strike with knockdown on ordinary enemies.
* Up + light performs a rising strike; down + light performs a downward
  strike, including an accelerated aerial plunge. Directional vertical
  hit windows allow attacks at different elevations.
* Grounded dodge costs 20 stamina: travel in facing / input direction,
  brief invulnerability from 0.035 to 0.20 seconds, then recovery.
* Shield bash costs 15 stamina, opens frontal guards, interrupts windups
  and creates a longer stagger window plus physical knockback.
* Separate charged strike preserves K's immediate heavy attack. Hold Q
  for 0.65s then release; full charge costs 25 stamina and deals 5 damage.
  Earlier release uses the ordinary heavy attack. There are no charge i-frames.
* Contextual, non-graphic finisher (E): one target, 2 HP or less, staggered
  or knocked down, within 32 units and facing the knight. The commander
  resists knockdown and is excluded from the finisher.
* Enemy knockback is clamped to patrol and platform boundaries. New
  downward and powered sword ribbons and distinct bash impact bursts.
* New 16 original key poses (4 each for bash, dodge, rising, downward)
  packed at both densities with the same world scale and bottom baseline.
  Original idle loops, level layout and presentation art are unchanged.
  Charge, fifth combo, finisher, and knockdown reuse existing/new clips
  rather than fully bespoke sequences. Animations/tuning still need
  hand-polish, visual and physical controller playtesting.
* Keyboard W/Up and S/Down are now directional attack modifiers; Space
  remains jump. Shared stamina HUD includes a charge-ready and eligible
  finisher prompt. New controls are listed above and in Settings.

Rebuild new atlases after the base packer: `node scripts/pack_advanced.mjs`.
Advanced tests: `godot --headless --path . --script res://tests/advanced_smoke.gd`.


## v0.13 — Combat animation and impact polish

* Sixteen new original poses at both sprite densities: charge windup, power
  release, contextual finishing cut, and descending/landing/settling sequence.
  Charge and finishing attacks no longer reuse their old heavy/counter art.
* Explicit contact keyframe index for all thirteen attacks, matched to
  existing strike timing. Anticipation accelerates into the contact frame,
  then holds briefly and settles into recovery. Damage and hitstop are
  emitted only after the contact pose has been selected.
* Short controlled attack steps, eased dodge acceleration, and a landing
  compression/settle duration based on incoming descent speed. The original
  movement speed, jump height, and damage/reach values are unchanged.
* Early follow-up light input is accepted, and the last 0.14 seconds of
  attack recovery accept one buffered dodge, bash, heavy, or guard command.
  Hitstop also captures one such command in addition to light/jump.
  A new hit clears pending commands; normal guard can resume when held.
* Enemy knockdown uses all four existing reaction frames: recoil, loss of
  balance, prone hold, kneel/recovery. A grounded impact dust/sound cue plays
  once per collapse; commander resistance is unchanged. Guard impact includes
  a small visual shield/body recoil without shifting the collision root.
* Added short, low-opacity sprite echoes on evasion and power attacks,
  delayed secondary sword streaks, and foot dust. Powered finishing impacts
  use up to 50ms local hitstop. Global time, music, and reduced-motion camera
  preference are unaffected. Art and control mappings from v0.12 are preserved.
* The new cape movement is baked into the sprite poses; it is not a separate
  simulated cloth rig. Enemy collapse uses existing art in a new sequence.
  Further manual animation refinement and graphical/controller playtesting
  are needed. The GIF preview is an offline composite of actual packed frames,
  not a gameplay capture.

Repack: `node scripts/pack_polish.mjs` after the base and advanced packers.
Preview: `node scripts/render_polish_preview.mjs /absolute/path.gif`.
Test: `godot --headless --path . --script res://tests/polish_smoke.gd`.


## v0.13.1 — Guard animation hotfix

The original six-frame guard atlas combines shield raising with a hit
recoil and recovery. v0.13 played the entire strip whenever guard was
held, which showed an unexplained backwards reaction even without an
enemy hit. Guard now raises through frames 0–3 and holds frame 3, with
no movement of the player root. Frames 4–5 are reserved for actual
blocked impacts, then return to frame 3. Releasing guard reverses the
raise from the current pose; attacks, movement, dodge and a fresh guard
press can interrupt the lowering animation. Parrying starts on the
contact pose and returning to continuously held guard skips raising
and does not open another perfect-parry window. A fresh press can
still parry. All original sprite atlases, shield stats, stamina costs
and other attacks are unchanged.

Tests: `godot --headless --path . --script res://tests/guard_smoke.gd`.
The comparison GIF is an offline composite of actual atlas frames,
not an engine capture. Manual graphical/controller verification remains
recommended.

## v0.14 — Phase 14.1: Environmental interaction

The Fallen Fortress now includes 15 breakable objects in the four existing
encounter sections. Original intact and damaged art is packed at 2x density.
Crates and barrels have 2 HP and are non-blocking clutter; barricades have 3 HP
and doors 4 HP, both physically obstruct walking until destroyed or bypassed.
Ordinary, heavy, charged, aerial/directional sword strikes and shield bash
damage nearby props using their directional/vertical attack bounds. Contextual
finishing strikes do not damage scenery. Solid props absorb the current
strike, even the breaking strike, and enemies' movement and melee line of
sight are limited by intact barriers; arrows collide with solid barriers via
the existing physics ray but do not damage them.

Destruction swaps to cracked art before breaking, releases collision,
produces independently moving wood splinters, dust, two original wood impact
sounds, brief local hitstop and restrained camera shake. Debris settles into
small non-colliding rubble. No rewards yet; collectible and health pickups
are reserved for subsequent phases. Enemy-gate unlocks remain independent
of prop destruction. Checkpoint retry preserves the state of props in earlier
sections, respawns current/later props, and clears transient fragments.
Victory replay restores the full layout. The original training arena and
all approved hero/enemy art and animation timings remain unchanged.

The physical debris and enemy obstacle navigation are simplified 2D models,
not rigid-body simulation or full pathfinding. Intact/damaged frames are
original standalone art; debris is procedural. Automated engine tests are
headless, and manual visual/audio/controller playtesting remains necessary.
The preview GIF is a composite of actual game assets with illustrative
slash/debris timing, not an engine capture.

Repack props: `node scripts/pack_props.mjs`.
Regenerate wood sounds only: `python scripts/build_prop_audio.py`.
Preview: `node scripts/render_props_preview.mjs /absolute/path.gif`.
Test: `godot --headless --path . --script res://tests/props_smoke.gd`.

## v0.14.2 — Phase 14.2: Platforming and environmental hazards

* Added five dynamic, one-way platforms: timber bridge over the first gap,
  crumbling stone over the second gap, optional elevated crumbling ledge,
  horizontal lift across the third gap and a vertical hoist near the gatehouse.
  The three original gaps remain jumpable even after the platforms collapse.
* Standing on a bridge gives 0.88 seconds of warning; stone ledges give 0.58.
  Visual shaking and existing wood/stone audio telegraph collapse, then
  collision disables, the deck disappears and fragments drop away.
* Horizontal and vertical lifts move on smooth reversible paths and use
  physics-body platform velocity to carry the knight. The existing jump
  speed, grace period, input buffering, landing poses and combat are preserved.
* Two floor traps and two falling-masonry hazards trigger only when the
  knight approaches. Each gives a 0.68-second visual and audio warning,
  an active collision window and a 1.55-second cooldown. Hazard damage
  bypasses shield guard but respects existing damage invulnerability and
  dodge i-frames. Each activation can inflict at most one point of damage.
* Six original 32-bit-inspired traversal assets. Effects use existing
  sound cues and simplified procedural falling fragments/dust.
* Checkpoint retry respawns the current and later dynamic platforms, preserves
  earlier collapse states and resets all hazards to their ready cycles.
  Victory replay restores the entire layout.
* Environmental interactions, all 15 destructible props and 9 defenders
  remain in place; the original training arena is unchanged. The added
  elevated route is optional and has no reward until the exploration phase.

Rebuild new art: `node scripts/pack_traversal.mjs`.
Preview: `node scripts/render_traversal_preview.mjs /absolute/path.gif`.
Test: `godot --headless --path . --script res://tests/traversal_smoke.gd`.
The preview is an offline asset composite, not engine capture. Tests are
headless and manual graphical/controller playtesting remains recommended.

## v0.14.3 — Phase 14.3: Secrets, treasure and relics

* Three optional elevated sandstone alcoves in the Outer Ramparts, Inner
  Battlements and Commander's Gatehouse. Each is reached by the existing
  jump controller from a nearby upper platform/hoist. Distinct cracked
  masonry hints at the secret. Strike the façade from the same elevation:
  two basic sword strikes or one heavy strike reveal the recess. An
  intact wall blocks entry; it drops collision and sheds dust and masonry
  fragments when revealed.
* Each chamber holds one treasure chest. Approach on foot to open it;
  remain nearby for the brief relic reveal and automatic collection.
  Pilgrim's Cross, Reliquary of the Watch and Vigil Cross are original
  fictional relics inspired by medieval devotional objects.
* Four optional restorative flasks (two vitality, two stamina) on elevated
  platforms. Red restores up to 2 HP, blue restores up to 40 stamina.
  Full resources do not consume the flask. No new input is needed.
* A relic counter appears beside the existing defender counter, plus a
  relic total on the victory screen. Relics are optional and have no
  combat stat benefit or gate requirement yet.
* Discovery and claimed relics persist across checkpoint retries throughout
  the current run. Open but unclaimed chests can be opened again after
  retry. Current/later section flasks replenish; previous section flasks
  stay consumed. A new run resets discovery, collected relics and flasks.
  No save-to-disk or inventory menu is implemented yet.
* Eight new original 32-bit-inspired artwork sprites: two chest states,
  two archway states, two relic types and two color-coded flasks.
  Existing hero and enemy animation, combat timing, traversal and gates
  remain unchanged. Chests are one-step visual swaps, with a short
  collectible reveal rather than a dedicated multi-frame lid animation.

Art packer: `node scripts/pack_exploration.mjs`.
Preview: `node scripts/render_exploration_preview.mjs /absolute/path.gif`.
Test: `godot --headless --path . --script res://tests/exploration_smoke.gd`.
The preview GIF is an offline demonstration of actual packed game assets,
not a capture from the running engine. Engine tests are headless; manual
visual, audio and physical-controller playtesting remains recommended.

## v0.14.4 — Expanded combat route and boss rebalance

This revision supersedes the previous exploration/platforming layout while
preserving the approved character art, input bindings, audio, sword effects
and presentation. The original training arena is unchanged.

* Exactly triple the old level width: 1,920 to 5,760 logical world units,
  with 18 screen-widths of terrain (320-unit field of view). Eight encounter
  sectors, seven physical encounter gates and eight checkpoints. 24
  standard defenders and one commander (25 total).
* Continuous traversable floor. Six one-way ledges are used exclusively
  for the six elevated archers (all at y=104, 40 units above ground).
  No pits, bridges, hoists, collapse ledges, falling masonry, crates,
  barricades, secret walls, relic chambers, flasks or chests in the active
  level. The previous prototype assets/scripts are retained in source so
  those systems can be revisited later.
* 22 destructible barrels and 14 spike traps. Two trap locations per combat
  sector; none in the final boss arena. Traps retain their visible/audible
  0.68-second warning, one-hit active window and cooldown. Checkpoints
  restore HP/stamina, earlier cleared enemies remain defeated on retry,
  prior barrel destruction persists, current/future barrels reset, and
  trap cycles reset. Victory restores the entire expanded level.
* Faster melee pursuit, longer detection/patrol ranges, shorter initial
  delays and attack/recovery timers. Swordsmen move at 79 instead of 47
  units/s; shield bearers 47 instead of 28; archers detect the knight up to
  178 instead of 135 horizontal units and fire more frequently.
* Directional combat recoil is stronger in the campaign: hero hurt impulses
  of 142/212 (light/heavy), lengthened hit reactions (0.34/0.46 sec),
  short local hitstop, body displacement on confirmed block, weapon
  bounce on enemy shield, enemy hurt/guard displacement, parry knockback,
  and recoil on fatal hits. Uses approved hurt, block and death frames.
* Commander has 28 HP (previously 12). A second phase begins at 14 HP:
  faster pursuit, reduced windup/recovery, increased frequency of two-HP
  power strikes, and a telegraphed short lunge. Double exclamation marks
  signal power strikes. Heavy/charged/counter attacks interrupt susceptible
  windups; a 1.28-second poise window prevents repeated stun locking.
  The boss resists knockdown and contextual finishers. All attacks retain
  telegraphs and facing so skilled dodge/parry/counter play is viable.
* Level HUD displays current sector and total defenders. Victory count
  reflects 25 defenders. Existing background art is reused with longer
  parallax travel; no new location-specific art has been generated.
* Level plan image shows actual encounter coordinates horizontally
  proportionally, with exaggerated vertical level separation.

Map: `node scripts/render_expanded_map.mjs /absolute/path.png`.
Engine checks: `godot --headless --path . --script res://tests/level_smoke.gd`,
`res://tests/combat_intensity_smoke.gd`, `res://tests/boss_duel_smoke.gd`,
`res://tests/props_smoke.gd` and `res://tests/traversal_smoke.gd` (plus
all previous active regression suites). The boss duel uses real keyboard
actions, starting at the boss checkpoint. It is a scripted verification,
not an assessment of human difficulty. Manual playtesting and difficulty
tuning remain necessary; this is a prototype, not a finished campaign.

## v0.14.5 — Mobile touch controls

The complete title/presentation flow now detects mobile and touchscreen
devices and displays a translucent bronze/ivory virtual controller during
gameplay. Use a landscape screen. The fixed 640 x 360 presentation retains
its original framing, with fractional scaling on touch devices to reduce
letterboxing. Menus use the engine's touch-to-mouse handling.

| Touch control | Action |
| --- | --- |
| Left directional pad, left/right | Run and turn |
| Pad, up or down + Slash | Rising or downward slash |
| Slash | Light attack; tap to chain |
| Heavy | Heavy strike |
| Jump | Jump (hold for full height) |
| Guard | Hold shield; tap just before impact for parry |
| Dodge | Evade |
| Bash | Shield bash |
| Charge | Hold until the ring fills, then release |
| Finish | Use when a nearby staggered enemy is eligible |
| Pause (top center) | Pause/resume through the menu |

The touch pad supports simultaneous directional modifiers; additional
fingers independently operate combat buttons. Each finger retains
ownership until released, and multiple fingers holding the same button
do not release it early. Pause, focus loss, cancelled touch, checkpoint
retry, death, victory and scene transitions clear held input. The desktop
keyboard and gamepad bindings remain in place. Settings > Touch Controls
cycles AUTO (touch device detection), ON (force overlay), and OFF
(keyboard/controller play); the preference is saved locally.
The standalone combat test scenes remain keyboard/controller sandboxes;
mobile controls are in the main presentation flow (F5).

Verification: `godot --headless --path . --script res://tests/mobile_smoke.gd`
injects multiple indexed screen-touch/drag events into the real scene,
validates movement, jump, aerial slash, guard, charged attack, inputs,
pause, reset and focus-loss behavior. This is source-level mobile input
support, not an exported Android APK or iOS IPA. Physical devices,
notch/safe-area variations, performance and platform export/signing
still need actual device testing.

## v0.14.6 — Browser/mobile playtest export

The Web preset targets Godot 4.8's single-threaded WebAssembly export
with its Compatibility renderer. It avoids requiring cross-origin
isolation, which simplifies deployment on a static HTTPS host. The
custom browser launch screen uses a user-initiated Play button, a
loading indicator, an error/reload state, and a landscape reminder.
The existing touch controls and the complete 25-defender campaign
are unchanged. Both hero sprite manifests are explicitly included
in the export; test scripts and raw source artwork are excluded.

### Build and run locally

Install Godot 4.8 and the matching export templates from the official
Godot release. Then:

```bash
bash tools/build_web.sh
python3 -m http.server 8080 --directory build/web
```

Open http://localhost:8080/ in a browser. Use landscape orientation
on your phone. The Web export must be served by HTTP(S), not opened
as a local HTML file. On desktop use the keyboard or controller.

### GitHub Actions and Pages

The **Sacred Oath — Web playtest** workflow creates a downloadable
`sacred-oath-web` build artifact on each main-branch push and attempts
to deploy it through GitHub Pages. The repository owner must configure
Settings > Pages > Source to **GitHub Actions** before deployment.
Once published, use the URL reported by the deployment job; the game
does not require a separate native app installation.

This is a browser playtest, not a signed iOS or Android application.
Actual mobile Safari/Android hardware performance and audio behavior
remain to be tested. The local export-pack check successfully loaded
the title, campaign and touch controls from a 21 MB exported PCK.


## v0.14.7 — Two attack buttons

The mobile overlay now has only Quick, Heavy, Jump, Guard, the existing
directional pad and pause. On desktop/controller, use the same two attack
bindings; dedicated bash, dodge, charge, and contextual finisher are no
longer mapped. Older version notes above describe historical controls.

| Attack | Input | Damage | Stamina |
|---|---|---:|---:|
| Quick (first slash) | Tap and release | 1 | 0 |
| Charged quick | Hold ≥0.40 s and release | 3 | 12 |
| Heavy | Tap and release | 3 | 0 |
| Charged heavy | Hold ≥0.65 s and release | 5 | 25 |

The ring fills while held; a sound and ready label signal full charge.
Early release or insufficient stamina gives the ordinary attack. Quick
combos, directional slashes, aerial attacks and parry counters remain.
Attacks are committed on release rather than on touch-down, so a held
button cannot produce an extra standard attack. Guard, interruption,
focus loss, cancelled touch and pause clear pending charges without firing.
The boss retains 28 HP and poise; evade its power attacks using movement
and jump rather than dodge. Timings and damage are initial tuning values.


## v0.14.8 — Minimal health and stamina

The top-left HUD now displays two continuous, unlabelled lines: red
health above gold stamina. Both shrink proportionally as their values
decrease, with a narrow dark track for contrast. The former framed
panel, text labels and segmented health blocks are removed; sector and
defender information remains unchanged.

## v0.14.9 — Combat sound and feedback

Swing audio starts during attack acceleration (110 ms before quick contact,
220 ms before heavy contact, clamped to attack start). Impact sounds and
hitstop still trigger at the authored contact pose. Enemy windups use
the same separation. Web SFX use pre-registered low-latency samples with
distance-based volume; desktop retains its positional voices. Actual
device and Bluetooth audio output latency may vary.

The knight flashes white once on reaching either charge threshold and
fades over 180 ms. Defeated enemies flash red for 220 ms even during
hitstop; effects apply only to the sprite alpha mask, not the screen.

## v0.15.0 — Encounter pacing

Defenders now coordinate within their own fortress sector. Sectors 1–2
allow one active attack windup at a time; later sectors can combine two
distinct attack lanes (ranged or opposite melee flanks), with staggered
contact timing. Ground defenders maintain a minimum approach gap and do
not chase through one another; attacks, knockback, and the knight can
still cross those spaces. Defenders in the next sector idle until the
knight reaches their sector. Attack telegraphs include a small timing
line (gold for normal attacks, red for commander power attacks). The
commander's solo cadence, health, and poise are unchanged. Existing
level geometry, gates, barrels, traps, ledges, controls, and vulnerability
rules are preserved. Human difficulty balancing remains provisional.

## v0.15.1 — The Commander

The commander salutes on approach. Watch the raised sword for an overhead
power strike and the low stance for a thrust. At 14 of 28 HP, Last Stand
adds a 30-unit forward lunge marked by gold arrows at his feet. His facing
locks during the windup. Jump clear or parry the thrust, then counter as
he recovers. The salute, phase title, and kneeling collapse preserve player
control. Continue past the fallen commander to the exit flag.

Run `godot --headless --fixed-fps 60 --script tests/commander_smoke.gd`
to check attack travel, phase cues, collapse, and checkpoint reset.
