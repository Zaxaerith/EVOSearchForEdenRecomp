# E.V.O.: Search for Eden Recomp

A native recompilation of **E.V.O.: Search for Eden** (USA), built on
[snesrecomp](https://github.com/RetroPortingToolKit/snesrecomp).

Evolution-themed action RPG for the SNES (No-Intro USA, 1.5 MiB SlowROM LoROM, 8 KiB battery-backed SRAM).



> **You must legally own a copy of the game.** No ROM data is distributed with
> this project, in the repository or in any release. The recompiled C is
> generated locally from your own copy and is never committed.

## Status

Working Hybrid AOT/LLE port (`recomp/symbols.toml` + `recomp/bank*.cfg`, built on
`snesrecomp` `v0.3.0-alpha` and `recomp-ui`):

- **AOT / LLE Configuration**: `461` tracked symbols (`54` `emit = true` in banks `$04/$06/$07/$1D/$27` plus `bank00` `auto_vectors` IRQ closure; `$00/$01/$03/$1E` isolated to LLE via `emit = false`), producing **`58` roots -> `69` exact AOT variants / `21` LLE variants** across `11` code banks (`14` generated C units).
- **Chapter 1 Hybrid vs Pure-LLE Regression** (71-command script, `6,662` frames):
  - **`11/11` checkpoints pixel-exact (`bgrx_diff = 0`)** and all periodic BMPs (`f=5600..6560`) byte-exact;
  - `sram`, `vram`, `cgram`, `oam`, `ppuw`, and `dma` **`11/11` exact** with **`unresolved_abandons = 0`**;
  - `enix_presents` (`f=300`), `mode7_system` (`f=1260`), and `title_push_start` (`f=3000`) match Pure-LLE across every dump including `wram` and `apu`; starting at `f=3146` (checkpoints `f=6213..6662`), `B04/B06/B07/B1D/B27` AOT block cycle batching introduces an approximate non-visual cycle offset in `wram` and `apu` while keeping pixels and PPU hardware state identical.
- **SRAM & Real Windowed WASAPI**: Fresh-process load of the 8 KiB `.srm` (`sha256: 6f77f465...`, `100` non-zero bytes) matches Pure-LLE byte-for-byte; 600-frame windowed Windows/WASAPI audio (`32040 Hz` stereo, `512` samples) runs at **`59.92 FPS`** with **`dropped = 0`** (`dropped_audible = 0`, `drop_runs = 0`).

## ROM identity

| | |
|---|---|
| File | `E.V.O. - Search for Eden (USA).sfc` |
| Publisher | Enix |
| Developer | Almanic |
| Year | 1993 |
| Mapping | lorom |
| Region | USA (North America) |
| Coprocessor | none |
| CRC32 | `dd49911e` |
| SHA-256 | `8481e47381bd98c27b9782b5727a5d5f0976fbb3aa3df25c2c42aa37e0586815` |

`tools/regen.sh` refuses to run against anything else, so a mismatched
revision fails immediately instead of producing subtly wrong output.

## Build

```sh
git submodule update --init --recursive
bash tools/regen.sh --rom "/path/to/E.V.O. - Search for Eden (USA).sfc"
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j
```

The ROM does not have to live in the repository — keeping it on your own
drive is the better habit, and `SNESRECOMP_ROM` sets the path once for a
shell. Without either, `tools/regen.sh` finds `E.V.O. - Search for Eden (USA).sfc` at the repo root,
then the path the setup wizard recorded in `rom.cfg`; `.gitignore` blocks
both from ever being committed.

`tools/regen.sh` verifies the ROM, generates `src/gen/*.c`, and re-syncs
`recomp/funcs.h`. Re-run it whenever you change anything under `recomp/`.

## Run

```sh
./build/EVOSearchForEdenSNESRecomp                                       # launcher picks the ROM
./build/EVOSearchForEdenSNESRecomp "/path/to/E.V.O. - Search for Eden (USA).sfc"  # or name it and skip the launcher
```

On Windows, use `tools/play_capture.ps1` to launch the Release binary with temp directories locked under `.tmp/` and Tier-2 hotspot logs saved into `.tmp/manual_captures/`:

```powershell
pwsh -NoProfile -File tools\play_capture.ps1 -NoLauncher
```

With no ROM on the command line the build opens the recomp-ui launcher: a ROM
picker with a verification badge, plus display / audio / input settings. Your
choice is cached in `rom.cfg` beside the executable, so the next launch opens
on it and "Skip launcher on boot" makes it immediate. If the launcher is not
built in (`--no-recomp-ui`), the host falls back to a native file picker.

Either way the ROM is checked against the digests above before anything boots
— a dump that could not have produced this build is refused at the door rather
than mis-executing ten frames in.

## Layout

| Path | What lives there |
|---|---|
| `recomp/` | Analysis input: `bank*.cfg`, `symbols.toml`, generated `funcs.h` |
| `rom_identity.txt` | ROM digests — read by the build, `tools/regen.sh` and CI |
| `src/` | Host code you own: `main.c`, `game_rtl.c` |
| `src/gen/` | Generated C. Never committed — regenerate locally |
| `snesrecomp/` | Framework submodule (owns `lib/recomp-net`, `lib/retcomm-rbengine`) |
| `tools/` | `regen.sh` (ROM → C pipeline) and `play_capture.ps1` (Windows play + Tier-2 capture wrapper) |
| `scripts/` | `package_release.sh` — player-facing zip |
| `framework_pins.txt` | Exact framework commits this project was scaffolded against |

## Porting from here

The scaffold stops where the game-specific work starts. In rough order:

1. **Make it boot.** `src/game_rtl.c` holds the frame driver. It starts on
   the framework's beam-aligned driver (`snesrecomp/runner/src/beam_frame_driver.h`):
   one frame per PPU field, interrupts taken where the beam latches them,
   the field rasterized from the raster journal. A title whose main loop it
   does not fit replaces those calls with its own driver.
2. **Name things.** Add entries to `recomp/symbols.toml` as you identify
   routines, then re-run `tools/regen.sh`. Set `emit = true` to promote one
   into ahead-of-time analysis; leave it false to keep it interpreted.
   Regen synchronizes the marked blocks in each bank cfg, creating missing
   configs. Only proven variants become AOT code. See `recomp/README.md`.
3. **Resolve dispatch misses.** After every run, deal with unresolved
   indirect targets before anything else — they are the reason a port
   diverges, and they are cheap to fix early.
4. **Never synthesise a result** to get past uncovered code, and never edit
   `src/gen/` by hand. Fix the config or the framework and regenerate.

## Multiplayer

Single player.

## License

This project's own source is under the license in `LICENSE`. The framework
carries its own terms — see `snesrecomp/LICENSE` and
`snesrecomp/THIRD_PARTY_ATTRIBUTION.md`. Neither covers the game data, which
is not distributed here.
