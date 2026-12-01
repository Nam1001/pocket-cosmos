# Pocket Cosmos

<p align="center">
  <img src="icons/play_store_feature_1024x500.png" alt="Pocket Cosmos Feature Graphic" width="760" />
</p>

<p align="center">
  <img src="icons/play_store_512.png" alt="Pocket Cosmos App Icon" width="110" />
</p>

**Pocket Cosmos** is a physics-based Suika/drop-merge Android puzzle arcade game built with **Godot 4.7.2 (GDScript, GL Compatibility renderer)** and integrated with **Google AdMob** (`godot-admob-plugin v5.1.0`).

Drop expressive living planets into a cosmic chamber, chain merges from **Moonlet (`2`)** all the way up to **Singularity (`1024`)**, crack armored **Meteorites** with nearby shockwaves, deflect off moving hurdles, and unleash tactical **Earth (`×2`)** wildcards!

---

## Core Features

- **10 Celestial Evolution Tiers (`2` → `1024`):**
  Moonlet (`2`) → Ember Rock (`4`) → Sunstone (`8`) → Terra (`16`) → Ice Giant (`32`) → Ringed Orb (`64`) → Nebula (`128`) → Blue Star (`256`) → Solar Core (`512`) → Singularity (`1024` + Big Bang bonus).
- **50 Handcrafted Stages across 10 Cosmic Sectors:**
  - Three goal types: **Orb Craft**, **Target Score**, and **Meteorite Shatter (`☄️`)**.
  - Sector physics modifiers: **Low-G**, **Hyper-G**, **Pinball Ricochet Walls**, **Tight Vaults**, **Drop Budgets**, **Static Pins**, **Plasma Bumpers**, and **Moving Orbit Patrols**.
- **Endless Mode (`32 → 1024` Dynamic Milestones):**
  - Tight, skill-focused arcade pacing with live next-tier targets, persistent `BEST` tracking, and `3×+` chain combo score bursts.
- **Tactical Earth (`×2`) Wildcard System:**
  - Persistent **Earth Wallet** starting at `3` Earths (with automatic daily refill back to `3` on a new day, plus `+1` bonus Earth on first-time Sector Boss clears).
  - Tap **`🌍 EARTH`** in any stage or Endless run to arm Earth (with **`↩ CANCEL`** safety), drag to aim with a **live vertical target-highlight ring & upgrade preview** (`128 → 256!`), and release to double any planet.
  - When empty (`0`), tap **`🌍 +2 ▶ WATCH AD`** to earn 2 more Earths via Rewarded Video (capped at 1 refill per Endless run to keep leaderboard runs balanced).
- **Sweep Power-Up & Revive Flow:**
  - **`SWEEP 2·4`** clears small `2` and `4` orbs in a tight spot (`1` free per run, rechargeable via Rewarded Video).
  - **1× Per-Run Revive** via Rewarded Video on `CHAMBER FULL!`.
- **Procedural Audio & Juice:**
  - Built-in synthesized cosmic BGM and SFX (`scripts/sound_fx.gd`), squash-and-stretch facial expressions (`idle`, `falling`, `happy`, `wince`, `panic`), camera shake, and confetti bursts—requiring zero external audio packs.

---

## Visual & Store Assets

| Preview | Scene / Asset | Path |
| :--- | :--- | :--- |
| <img src="assets/promo_scenes/sun_ice_planet_merge_1796070614964.jpg" width="220" /> | **Sun & Ice Planet Merge** | [assets/promo_scenes/sun_ice_planet_merge_1796070614964.jpg](assets/promo_scenes/sun_ice_planet_merge_1796070614964.jpg) |
| <img src="assets/promo_scenes/cosmic_planet_orbs_chamber_1796070620313.jpg" width="220" /> | **Cosmic Chamber** | [assets/promo_scenes/cosmic_planet_orbs_chamber_1796070620313.jpg](assets/promo_scenes/cosmic_planet_orbs_chamber_1796070620313.jpg) |
| <img src="assets/promo_scenes/cosmic_merge_earth_pixar_still_1796070628780.jpg" width="220" /> | **Earth Wildcard (`×2`)** | [assets/promo_scenes/cosmic_merge_earth_pixar_still_1796070628780.jpg](assets/promo_scenes/cosmic_merge_earth_pixar_still_1796070628780.jpg) |
| <img src="assets/promo_scenes/cosmic_galaxy_singularity_finale_1796070631516.jpg" width="220" /> | **Singularity (`1024`) Finale** | [assets/promo_scenes/cosmic_galaxy_singularity_finale_1796070631516.jpg](assets/promo_scenes/cosmic_galaxy_singularity_finale_1796070631516.jpg) |

Store & launcher icons are stored in [`icons/`](icons/) and [`assets/store/`](assets/store/).

---

## Project Structure

```text
pocket-cosmos/
├── project.godot            # Godot 4.7.2 config (540×960 portrait, GL Compatibility, AdMob App ID)
├── export_presets.cfg       # Android export configuration (com.dipanshu.pocketcosmos)
├── scenes/
│   ├── main.tscn            # Home, 10 Cosmic Sectors grid, Gameplay HUD, Pause, Guide & Result modals
│   └── ball.tscn            # RigidBody2D planet prefab
├── scripts/
│   ├── main.gd              # Core game loop, Earth wallet & targeting, Endless/Stage progression, save I/O
│   ├── ball.gd              # Merge physics, Earth wildcard doubling, meteorite cracking & facial moods
│   ├── ball_data.gd         # 10 celestial tiers, procedural planet & face rendering
│   ├── stages_data.gd       # 50 curated stages & 10 sector color themes
│   ├── hurdle.gd            # Static pins, plasma bumpers, and moving orbit patrols
│   ├── ad_controller.gd     # Poing AdMob v5.1.0 rewarded ad wrapper (auto test/prod ID switch)
│   ├── sound_fx.gd          # Procedural Web/PCM cosmic synth BGM & SFX
│   ├── space_bg.gd          # Dynamic nebula & starfield backdrop
│   ├── ui_juice.gd          # Bevel 3D button styling & pop/fade tweens
│   ├── merge_fx.gd          # Shockwave rings & floating score popups
│   └── confetti_fx.gd       # Particle celebration bursts
├── addons/admob/            # Poing Studios godot-admob-plugin v5.1.0
├── icons/                   # Android adaptive launcher icons & Play Store 512 / 1024×500 graphics
├── assets/
│   ├── promo_scenes/        # 4 approved Pixar-3D promotional stills
│   └── store/               # Store graphics & icon concepts
└── promo_video/             # FFmpeg/Python Play Store promo video generator scripts (.gdignore'd)
```

---

## Development & Build Setup

### Prerequisites
- **Godot Engine 4.7.2** (`GL Compatibility` renderer)
- **Android SDK Command-Line Tools** + **OpenJDK 17** (for Gradle Android export)
- **ADB** (for testing directly on an Android device via USB)

### Run Locally (Desktop / Headless Check)
```bash
godot4 --path .
# Or jump straight to a stage for testing:
godot4 --path . -- --stage 5
```

### Build & Deploy Debug APK to Android
```bash
godot4 --headless --export-debug "Android" build/pocket_cosmos_debug.apk
adb install -r build/pocket_cosmos_debug.apk
adb shell am start -n com.dipanshu.pocketcosmos/com.godot.game.GodotApp
```

### Release Bundle (`.aab`) Notes
- `scripts/ad_controller.gd` automatically uses Google's official test rewarded unit ID in debug builds (`OS.is_debug_build()`) and switches to the live rewarded ad unit ID in release builds.
- Configure your private release keystore in `export_presets.cfg` locally (never commit `.keystore` files), then run:
```bash
godot4 --headless --export-release "Android" build/pocket_cosmos_release.aab
```
