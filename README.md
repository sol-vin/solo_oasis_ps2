# Solo Oasis : Unlimited Places — PlayStation 2 Edition (`solo_oasis_ps2`)

Complete PlayStation 2 port of **`soupjam_2026`** (*"Solo Oasis : Unlimited Places"*, Godot 4.7 — 32 rooms across the Apartment Hub, Beef, Chicken, Veggie, and Poisonous Mushroom Finale tracks) built on the **Citrine PS2 Engine** (`Z:\citrine`).

## Highlights & PS2 Hardware Architecture

- **Code-First Contiguous Per-Room DVD Layout ([`main.cr`](main.cr))**:
  - Uses `Citrine.disc_layout` (`media :dvd`, `contiguous_zones!`) to pack `GLOBAL.PAK` followed by **32 zero-gap physical LBA room blocks** (`R00.PAK` .. `R31.PAK`).
  - Inside every room `.PAK`, sectors are ordered `[COV1 .OVL -> Static .CBM / .CCOL / .CBT / .VAG / .CSEQ -> SPU2 .CAS Stream]` so loading a room and streaming its audio requires zero optical head thrashing.
- **Strict Single-Room Memory Residency (`COV1` MIPS R5900 Overlays)**:
  - Only **1 room's code overlay (`ovl/r00.ovl` .. `ovl/r31.ovl`) and `:room` GS VRAM / EE RAM / SPU2 SFX** ever reside in PlayStation 2 memory at any time.
  - Peak combined footprint across all 32 rooms: **31 / 64 GS texture slots**, **945 KB / 1,856 KB GS VRAM**, and **339 KB / 1,904 KB SPU2 RAM**.
- **Diegetic SoupJam Boot & Sky Loading Screens ([`src/shared/loading_screen.cr`](src/shared/loading_screen.cr))**:
  - Initial boot displays only the centered **SoupJam 2026** logo (`boot.cbt`) with zero text while `starting_room` loads in behind it.
  - Every room-to-room transition fill-fits `starting_room`'s sunlit sky texture (`l_sky.cbt`) across `640x448` with a textless loading bar carrying just the active soup track logo (`Beef`, `Chicken`, `Veggie`, or `Mushroom` from `l_soups.cbt`) — or the **SoupJam 2026** logo when loading `starting_room`.
- **`the_press_conference` 22m 47s Studio-DSP Audio & `.cseq` Timeline ([`tools/timeline_baker.cr`](tools/timeline_baker.cr), [`src/shared/sequence_player.cr`](src/shared/sequence_player.cr))**:
  - Project-specific `SoloOasisAssetTools::TimelineBaker` pre-mixes all 4 Godot `AnimationPlayer` buses (`Speech` with Overdrive + Stage PA Reverb + 5,952 Hz LPF + sidechain ducking keyed by `In Head Thoughts`; `In Head Thoughts` with 5-band vocal resonance EQ + 8.2 kHz LPF + tight 0.08 Reverb; `Music`; and `SFX`) into `timeline.cas` (`18.3 MB` 24 kHz SPU2 ADPCM stream) paired with a `2,824 B` 4-byte aligned `timeline.cseq` keyframe track slaved to the hardware stream clock.

## Building & Testing

```powershell
Set-Location Z:\solo_oasis_ps2
$env:CRYSTAL_PATH = "$(crystal env CRYSTAL_PATH);Z:\citrine\src;Z:\citrine\lib"

# 1. Re-condition all 32 rooms from Z:\soupjam-2026 (optional; pre-built in assets/)
crystal run --release tools/build_assets.cr

# 2. Regenerate all 32 COV1 room overlay entrypoints from build/asset_report.json
crystal run tools/generate_rooms.cr

# 3. Compile main.cbc + all 32 COV1 MIPS overlays & build contiguous PS2 DVD image
Z:\citrine\bin\citrine.exe iso main.cr -o solo_oasis_ps2.iso --release --map

# 4. Run DVD sector contiguity & headless PCSX2 32-room soak tests
crystal spec spec/disc_contiguity_spec.cr spec/ps2_soak_spec.cr
```
