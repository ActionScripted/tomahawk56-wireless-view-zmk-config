# Tomahawk 56

ZMK firmware for a wireless Tomahawk56 with nice!view displays, per-key layer
lighting, pointing controls, ZMK Studio, and local reproducible builds. This is
a fork of
[Tomahawk-Keyboards/tomahawk56-wireless-view-zmk-config](https://github.com/Tomahawk-Keyboards/tomahawk56-wireless-view-zmk-config).

## Keymap

[![Generated Tomahawk56 keymap](docs/keymap.svg)](docs/keymap.svg)

The five-layer layout is derived from Dygma Defy's Cruiser layout:

- Hold `F` or `J` for Symbols.
- Hold `D` or `K` for Functional.
- Hold `S` or `L` for Magic.
- On an active layer, tap either Space/Cmd thumb to latch or unlatch that layer;
  hold it for Cmd.
- Squeeze the lower two keys of either outer column for Settings.

### Layer keys

Layer letters are tap-preferred: release within 150 ms to type the letter, even
if another key overlaps. Hold past 150 ms to activate the layer; a target key
pressed before then is buffered until the layer activates. This works the same
on both hands and all three layers.

Typing guards always force the letter: a press within 60 ms of the previous key,
a repeat of the same letter within 200 ms, or Space as the next key before the
150 ms are up. To latch a layer or use Cmd on it, hold the letter for 150 ms
first.

### Thumb keys

Thumbs are listed from the outer edge inward and mirror across halves, except
the innermost pair.

| Thumb      | Tap                    | Hold   |
| ---------- | ---------------------- | ------ |
| Outer      | Tab                    | Ctrl   |
| Second     | Backspace              | Shift  |
| Third      | Space                  | Cmd    |
| Innermost  | Escape (L) / Enter (R) | Option |

Ctrl, Shift, and Option activate on the next key's press or after 175 ms, even
right after typing. Release the thumb before pressing the next key when you want
the tap.

- **Backspace/Shift:** tapping Backspace then immediately holding the same thumb
  gives Shift, so you can correct and capitalize. For repeated deletion, tap
  repeatedly or use plain Backspace on Functional (`D`/`K` held, then `Y`).
- **Space/Cmd on Base:** recent typing forces Space; otherwise Cmd resolves when
  a nested key is released or after 225 ms. Tap and re-press within 200 ms to
  repeat Space.
- **Space/Cmd on a layer:** tap to toggle the layer; Cmd activates on the next
  key's press or after 225 ms.

### Settings layer

Settings is latched and blocks normal typing. Any thumb or the outer-column
squeeze returns to Base. Most controls are on the left half.

| Position                    | Color             | Action                                       |
| --------------------------- | ----------------- | -------------------------------------------- |
| Left/right top outer corner | red               | Enter that half's bootloader                 |
| `1`–`4`                     | blue              | Select Bluetooth profile 1–4                 |
| Selected profile            | green / white     | Connected / advertising                      |
| `5`                         | red               | Clear all four host pairings; irreversible   |
| Left outer key, second row  | orange            | Unlock ZMK Studio                            |
| `Q` / `W`                   | teal / light blue | Prefer USB / Bluetooth output                |
| Preferred output            | green             | Currently selected output preference         |
| `S` / `D` / `F`             | yellow            | RGB toggle / brightness down / brightness up |
| `B`                         | green             | Show battery levels on both halves           |
| Any thumb                   | white             | Return to Base                               |

Clearing pairings with `5` does not affect the bond between the halves; only
`reset.uf2` erases all settings.

### Lighting

Each layer has its own per-key colors (shown as borders in the keymap image).
Settings additionally marks the active profile and output preference. The left
half syncs layer and brightness to the right. RGB turns on at power-up, dims off
when idle, wakes on activity, and can be toggled off from Settings.

### Crash recovery

A fatal firmware error reboots that half instead of freezing it. The sign is a
lighting restart and a brief reconnect while typing.

## Setup

Install Git, [Docker Desktop](https://www.docker.com/products/docker-desktop/)
(or a compatible Docker Compose runtime), and [mise](https://mise.jdx.dev/).
Start Docker, then bootstrap the pinned tools, isolated West workspace, and Git
hooks:

```sh
make setup
```

This is safe to rerun.

## Building

```sh
make build
```

Builds run `scripts/build.sh` inside the `zmkfirmware/zmk-build-arm` image from
`compose.yaml`, mirroring the targets in `build.yaml` (also used by GitHub
Actions). Images are copied to `artifacts/left.uf2`, `artifacts/right.uf2`, and
`artifacts/reset.uf2`. West projects and build output live under `.build/`.

The ZMK, Zephyr, and LED widget sources follow upstream branches, and local
builds keep using the copies already downloaded. Run `make update` before a
build to pick up upstream fixes.

## Flashing

Keep both halves powered on. Enter Settings, then press the red top outer
corner on the half being flashed to expose its UF2 drive.

On macOS:

```sh
make flash        # left, then right
make flash-left   # left only
make flash-right  # right only
```

The script waits for exactly one UF2 volume, mounts the bootloader if needed,
and waits for the reboot. Disconnect other UF2 devices first.

On any platform, copy `artifacts/left.uf2` or `artifacts/right.uf2` onto the
mounted drive as-is, then wait for the drive to disappear before unplugging.

### Versions

Each saved version is a git tag plus its firmware in `versions/`, which is local
and survives `make distclean`.

```sh
make versions                         # list them
make flash VERSION=v1                 # go back to one
make save-version NOTE="what changed" # save the current commit and build
```

### Settings reset

`make flash-reset` flashes `reset.uf2`, erasing all settings on that half: split
bonding on either half, plus the Studio keymap and host Bluetooth profiles on
the left. Re-pair whatever was forgotten. If only Studio overrides are the
problem, a normal flash or `make clear-pinned-keymap` is safer.

## Editing the keymap

Edit `config/tomahawk56.keymap` directly, or use a visual editor such as
[customkeymap.com](https://customkeymap.com/) or
[keymap-editor](https://nickcoutsos.github.io/keymap-editor/). Afterwards,
regenerate the keymap image and commit it:

```sh
make keymap
```

This writes `docs/keymap.svg` using the pinned `keymap-drawer`, the West
physical layout (run `make init` if missing), `keymap_drawer.config.yaml`, and
colors derived from the firmware's lighting maps.

### ZMK Studio

[ZMK Studio](https://zmk.studio/download) edits the keymap live over USB on the
left half. It is locked by default; unlock it from Settings with the orange key.
Studio saves to the board, not this repository, and its bindings override the
compiled keymap until cleared. The first boot after flashing a new build
discards them while keeping pairings, so commit lasting changes to the keymap
file.

## Development

| Command                                | Purpose                                                          |
| -------------------------------------- | ---------------------------------------------------------------- |
| `make setup`                           | Install pinned tools, initialize West, and install hooks         |
| `make init`                            | Initialize or refresh the isolated West workspace                |
| `make update`                          | Fetch the latest ZMK, Zephyr, and LED widget fixes               |
| `make build`                           | Build `left.uf2`, `right.uf2`, and `reset.uf2`                   |
| `make build-left` / `build-right`      | Build one half                                                   |
| `make build-reset`                     | Build only the settings-reset image                              |
| `make keymap`                          | Generate `docs/keymap.svg`                                       |
| `make test`                            | Run the native-simulator behavior tests                          |
| `make test TEST=thumb-mod`             | Run one suite, or a case such as `thumb-mod/1-fast-roll-through` |
| `make lint`                            | Check C, Python, shell, and YAML files                           |
| `make format`                          | Format C, Python, and shell files                                |
| `make flash`                           | Flash left then right on macOS                                   |
| `make flash-left` / `flash-right`      | Flash one half on macOS                                          |
| `make flash-reset`                     | Erase all persistent settings on the connected half              |
| `make live-keymap`                     | Compare the live Studio keymap with the compiled keymap          |
| `make clear-pinned-keymap`             | Remove Studio-saved bindings without losing pairings             |
| `make clean`                           | Remove build/test output, keeping dependencies                   |
| `make distclean`                       | Remove the West workspace, dependencies, and all output          |

`make help` prints the full list, including per-language `lint-*` and
`format-*` targets. Tool versions are pinned in `.mise.toml`, and Lefthook runs
the matching checks before commits.

The simulator tests feed timed key events into ZMK and compare the resulting
keycodes against expectations; each directory under `tests/` documents its
scenarios. Before each run, `scripts/check-test-behaviors.py` verifies the
shared behavior definitions against `config/tomahawk56.keymap`. Snapshot files
should change only when behavior intentionally changes.

[AGENTS.md](AGENTS.md) describes how the firmware sources are organized and what
must stay stable.

## Troubleshooting

If the keyboard doesn't match the checked-in keymap, connect the left half over
USB and run `make live-keymap`. It lists every position overridden by saved
Studio bindings; `make clear-pinned-keymap` removes them while keeping pairings.

- **Diagnostic can't find the devicetree:** run `make build-left` first.
- **No Studio response:** use the left half, unlock Studio from Settings, and
  check that the USB cable carries data.
- **Docker errors:** start Docker Desktop or your Docker-compatible runtime.
- **Missing West workspace:** run `make init`.
- **UF2 drive never appears:** keep both halves powered, retry Settings plus the
  red corner, double-tap physical reset if accessible, or try another cable.
- **macOS sees but can't mount the UF2 disk:** unplug and retry, change
  port/cable, reboot, or flash from Linux or Windows. Recent macOS FSKit
  versions can reject the bootloader's virtual FAT volume.
- **Mouse keys fail over Bluetooth after flashing:** delete and re-pair the
  keyboard; pointing support changes the HID descriptor.
- **Right-side lighting doesn't follow the left:** confirm both halves are on
  and bonded, then power-cycle both. Use `reset.uf2` only if re-bonding is
  needed.

The power switches are beside the USB-C connectors; on both halves, `On ← Off`.

## Links

[ZMK documentation](https://zmk.dev/) ·
[ZMK Studio](https://zmk.studio/download) ·
[Tomahawk Keyboards FAQ](https://tomahawk-keyboards.com/pages/faq)
