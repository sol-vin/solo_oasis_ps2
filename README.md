# Solo Oasis : Unlimited Places — PlayStation 2 Edition (`solo_oasis_ps2`)

Complete PlayStation 2 port of **`soupjam_2026`** (*"Solo Oasis : Unlimited Places"*, Godot 4.7 — 32 rooms across the Apartment Hub, Beef, Chicken, Veggie, and Poisonous Mushroom Finale tracks) built on the **Citrine PS2 SDK** (`Z:\citrine`).

<p>
  <a href="https://github.com/sol-vin/solo_oasis_ps2/actions/workflows/ci.yml"><img src="https://github.com/sol-vin/solo_oasis_ps2/actions/workflows/ci.yml/badge.svg" alt="Solo Oasis PS2 CI & Release" /></a>
</p>

## Architecture & Highlights

- **100% GC-Managed Zero-Pointer Crystal (`0` Raw `Pointer` / `malloc` / `GC.free` Calls)**:
  - Persistent cross-room state lives in `class SoloOasis::GameState` ([`src/shared/ipc.cr`](src/shared/ipc.cr)), passed directly to every room via `Citrine::OverlayScene(SoloOasis::GameState)` and `Citrine.export_overlay(RoomScene, SoloOasis::GameState)`.
  - Room props, bird AI (`Array(Bird)`), dungeon blinking eyes (`Array(BlinkingEye)`), disappearing logs, floating chess pawns, clouds, and interactive focus grids (`Citrine::UI::FocusGrid`) use idiomatic Crystal value `struct`s, `class`es, `SpriteSheet`s, `Audio::SoundGroup`s, and `Citrine::BinaryReader` ([`src/shared/sequence_player.cr`](src/shared/sequence_player.cr)).
- **Declarative Contiguous Per-Room DVD Layout ([`main.cr`](main.cr))**:
  - Uses `Citrine.disc_layout` (`media :dvd`, `contiguous_zones!`) with `rooms "src/rooms/r*.cr", assets_dir: "assets/rooms", pack_prefix: "R"` to pack `GLOBAL.PAK` followed by **32 zero-gap physical LBA room blocks** (`R00.PAK` .. `R31.PAK`).
  - Inside every room `.PAK`, sectors are ordered `[COV1 .OVL -> Static .CBM / .CCOL / .CBT / .VAG / .CSEQ -> SPU2 .CAS Stream]` so loading a room and streaming its audio requires zero optical head thrashing.
- **Strict Single-Room Memory Residency (`COV1` MIPS R5900 Overlays)**:
  - Only **1 room's code overlay (`ovl/r00_starting_room.ovl` .. `ovl/r31_credits.ovl`) and `:room` GS VRAM / EE RAM / SPU2 `.vag` SFX** ever reside in PlayStation 2 memory at any time.
  - `Citrine::Overlay.unload` automatically reclaims 100% of room VRAM, stops and frees all room SPU2 `.vag` handles, cancels room fibers, and sweeps the heap across transitions.
- **Diegetic SoupJam Boot & Sky Loading Screens ([`src/shared/loading_screen.cr`](src/shared/loading_screen.cr))**:
  - Initial boot displays only the centered **SoupJam 2026** logo (`boot.cbt`) while `starting_room` loads in behind it.
  - Every room-to-room transition fill-fits `starting_room`'s sunlit sky texture (`l_sky.cbt`) across `640x448` with a textless loading bar carrying the active soup track logo from `SpriteSheet` `l_soups.cbt` (or the **SoupJam 2026** logo when returning to `starting_room`).
- **`the_press_conference` 22m 47s Studio-DSP Audio & `.cseq` Timeline ([`tools/timeline_baker.cr`](tools/timeline_baker.cr), [`src/shared/sequence_player.cr`](src/shared/sequence_player.cr))**:
  - `SoloOasisAssetTools::TimelineBaker` pre-mixes all 4 Godot `AnimationPlayer` buses (`Speech` with Overdrive + Stage PA Reverb + 5,952 Hz LPF + sidechain ducking; `In Head Thoughts` with 5-band vocal resonance EQ + 8.2 kHz LPF + tight Reverb; `Music`; and `SFX`) into `timeline.cas` (`18.3 MB` 24 kHz SPU2 ADPCM stream) paired with a `2,824 B` `timeline.cseq` keyframe track read via `Citrine::BinaryReader` and slaved to the hardware stream clock.

## Building & Testing Locally

```powershell
Set-Location Z:\solo_oasis_ps2
$env:CRYSTAL_PATH = "$(crystal env CRYSTAL_PATH);Z:\citrine\src;Z:\citrine\lib"

# 1. Re-condition all 32 rooms from Z:\soupjam-2026 (optional; pre-built in assets/)
crystal run --release tools/build_assets.cr

# 2. Regenerate all 32 COV1 room overlay entrypoints from build/asset_report.json
crystal run tools/generate_rooms.cr

# 3. Compile main.cbc + all 32 COV1 MIPS overlays & build contiguous PS2 DVD image
Z:\citrine\bin\citrine.exe iso main.cr -o solo_oasis_ps2.iso --release --map

# 4. Run DVD sector contiguity & headless PCSX2 32-room hardware soak tests
crystal spec spec/disc_contiguity_spec.cr spec/ps2_soak_spec.cr
```

## Continuous Integration & GitHub Releases (`.github/workflows/ci.yml`)

Every push to `main`, `v*` version tag, or manual `workflow_dispatch`:
1. Builds `citrine` (`--release`), verifies `crystal tool format --check`, and enforces **0 raw pointers** across `main.cr` and `src/**/*.cr`.
2. Compiles all 32 `COV1` room overlays and generates `solo_oasis_ps2.iso` + `solo_oasis_ps2.lba_map.txt`.
3. Runs `spec/disc_contiguity_spec.cr` to verify zero-gap physical LBA contiguity across `GLOBAL.PAK` and `R00.PAK` .. `R31.PAK` (plus optional Windows headless PCSX2 32-room soak when `ENABLE_PCSX2_CI=1` and `PCSX2_BIOS_URL` are set).
4. Publishes `solo_oasis_ps2.iso`, `solo_oasis_ps2.lba_map.txt`, and `SHA256SUMS.txt` directly to **GitHub Releases**.
