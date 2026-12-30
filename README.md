# Solo Oasis : Unlimited Places (PlayStation 2)

PlayStation 2 port of *Solo Oasis : Unlimited Places*, the collaborative 32-room SoupJam 2026 exploration game, built with the [Citrine](https://github.com/sol-vin/citrine) PlayStation 2 SDK.

## Download

Download the ready-to-play PlayStation 2 disc image directly from [**solo_oasis_ps2.iso (Latest Release)**](https://github.com/sol-vin/solo_oasis_ps2/releases/latest/download/solo_oasis_ps2.iso), or browse all builds and checksums on the [Releases](https://github.com/sol-vin/solo_oasis_ps2/releases) page. Load `solo_oasis_ps2.iso` directly in [PCSX2](https://pcsx2.net/) to play.

## Screenshots (PCSX2)

<p align="center">
  <img src="docs/screenshots/pcsx2_starting_room.png" alt="The Starting Room running in PCSX2" width="49%" />
  <img src="docs/screenshots/pcsx2_pineapple.png" alt="Pineapple running in PCSX2" width="49%" />
</p>
<p align="center">
  <img src="docs/screenshots/pcsx2_dungeon2.png" alt="Dungeon 2 running in PCSX2" width="49%" />
  <img src="docs/screenshots/pcsx2_sunday_drive.png" alt="A Sunday Drive running in PCSX2" width="49%" />
</p>
<p align="center">
  <img src="docs/screenshots/pcsx2_architect.png" alt="The Architect running in PCSX2" width="49%" />
  <img src="docs/screenshots/pcsx2_press_conference.png" alt="The Press Conference running in PCSX2" width="49%" />
</p>

## Building from Source

Building the PlayStation 2 ISO requires the [Citrine](https://github.com/sol-vin/citrine) CLI (`citrine`), available as a prebuilt binary from [Citrine Releases](https://github.com/sol-vin/citrine/releases/latest) or built from source with [Crystal](https://crystal-lang.org/). All pre-conditioned game assets are already included in this repository, so no external MIPS toolchain or asset conversion step is required.

If `citrine` is already on your `PATH`, clone this repository and build `solo_oasis_ps2.iso`:

```sh
git clone https://github.com/sol-vin/solo_oasis_ps2.git
cd solo_oasis_ps2
citrine iso main.cr -o solo_oasis_ps2.iso --release
```

To build `citrine` from source first and then compile the disc image:

```sh
git clone https://github.com/sol-vin/citrine.git
cd citrine
shards install
crystal build src/citrine.cr -o bin/citrine --release
cd ..

git clone https://github.com/sol-vin/solo_oasis_ps2.git
cd solo_oasis_ps2
../citrine/bin/citrine iso main.cr -o solo_oasis_ps2.iso --release
```

Once built, open `solo_oasis_ps2.iso` in PCSX2 or run `citrine run solo_oasis_ps2.iso` to launch it directly.

## Editing & Building in Citrine Web Studio (100% In-Browser)

You can also open, edit, inspect all 32 rooms & PS2 assets, and master a bootable `solo_oasis_ps2.iso` directly in your browser without installing any tools:

1. Open [**Citrine Web Studio**](https://sol-vin.github.io/citrine/studio/) (or run `citrine editor`).
2. Switch to the **Load** tab, click **Pull from GitHub**, enter `sol-vin/solo_oasis_ps2`, and click **Pull Repo**.
3. Click **Build .ISO** to compile `BOOT.ELF`, all 32 `COV1` dynamic room overlays, and the contiguous DVD-ROM `.ISO` client-side in WebAssembly.
