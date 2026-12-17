# katana-duel

An animated [Plymouth](https://www.freedesktop.org/wiki/Software/Plymouth/) boot splash for Arch-based systems (developed on CachyOS): a swordswoman duels a shadow samurai in a moonlit castle courtyard while the system boots.

![preview](docs/preview.png)

*Preview image: composite of theme frames laid out the way the script places them. It is not a screenshot of a real boot.*

## Features

- Pure Plymouth **script** theme (no QML, no extra services, no network).
- Two synchronized 16-frame sprite loops (heroine and enemy). The enemy attacks, is struck, collapses and burns away, then a new one fades in on the next loop.
- Falling petals over a static artwork background; a boot-progress bar at the bottom.
- Animation speed is calibrated at runtime against Plymouth's own elapsed time, so it does not depend on the display's refresh rate (`TARGET_FPS`, default 7).
- Two-stage, reversible installer with backups, Limine hash verification and a rollback script.

## Progress bar: what it means

The bar follows `Plymouth.SetBootProgressFunction`. Plymouth derives that value from previous boot timings, so it is an **estimate**, not a measured percentage (the theme never prints a number). It can be rough for the first one or two boots after install. If no progress is reported (or in shutdown/reboot mode) the bar shows an indeterminate shimmer instead. The character animation runs independently of progress.

## Requirements and tested setup

- Plymouth with the `script` module, `mkinitcpio` with the `plymouth` hook in `HOOKS`.
- The installer targets **Limine + `limine-mkinitcpio-hook`** (CachyOS default for that bootloader). It rebuilds the initramfs with `limine-mkinitcpio` and verifies the BLAKE2 hashes in `limine.conf`. With Limine's `ENABLE_VERIFICATION=yes`, a plain `mkinitcpio -P` or `plymouth-set-default-theme -R` can leave `limine.conf` out of sync with the initramfs and make the system unbootable, so the scripts avoid both.
- Tested on exactly one machine: CachyOS, KDE Plasma 6, Limine, Plymouth 26.134.222, Intel iGPU + NVIDIA RTX 3050 (hybrid), 1920x1080, Secure Boot disabled. Other setups may need changes. For GRUB or systemd-boot, replace the rebuild step with your distribution's command (see `activate()` in `install.sh`).
- Script messages are in Azerbaijani; see `README.az.md` for the same guide in Azerbaijani.

## Install

```bash
git clone https://github.com/<you>/katana-duel.git && cd katana-duel
./verify-boot-files.sh          # read-only: limine.conf hashes match /boot files?
./test.sh                       # static checks, no system changes
./install.sh stage              # backup + copy theme to /usr/share/plymouth/themes/katana-duel
```

Preview from a real TTY (Ctrl+Alt+F3, not from a graphical session). The preview does not modify `/etc/plymouth/plymouthd.conf`; it bind-mounts a temporary config for the duration:

```bash
./preview.sh 20
```

Then activate (selects the theme, rebuilds the initramfs through `limine-mkinitcpio`, verifies hashes and that the theme is inside every initramfs):

```bash
./install.sh activate
```

If any step reports an error, **do not reboot**; run `./rollback.sh`.

## Rollback

```bash
./rollback.sh                   # restore previous theme config, rebuild, verify
./rollback.sh --remove-theme    # also delete /usr/share/plymouth/themes/katana-duel
./rollback.sh --restore-files   # emergency: restore saved initramfs + limine.conf (no rebuild)
```

Backups live in `/var/backups/plymouth-dual-katana/<timestamp>/`. Limine snapshot entries use their own older initramfs images and are not touched; they are a fallback boot path if something goes wrong.

## Tuning

At the top of `theme/katana-duel/katana-duel.script`: `TARGET_FPS`, `HERO_X_FRAC` / `FOE_X_FRAC` (positions), `BASE_Y_FRAC` (ground line), `EFFECTS` (set `0` to disable petals), `BAR_*`. After editing run `./install.sh stage --reinstall`, then `./install.sh activate`.

## Rebuilding the assets (optional)

Needs `numpy` and `Pillow`. Sprite sheets must be 4x4 on a flat green background:

```bash
python3 tools/build_duel.py --bg background.jpg --hero hero-sheet.jpg --foe enemy-sheet.jpg --out theme/katana-duel
```

The tool chroma-keys the sheets (including semi-transparent effects), aligns frames on the feet, scales them for 1080p, writes the PNGs and generates the theme script from `tools/duel.script.in`. Add `--flip-foe` if the enemy faces the wrong way.

## Troubleshooting

- **Black screen:** run `./preview.sh` and read `/tmp/plymouth-preview.log`. If the preview works, check the initramfs: `sudo lsinitcpio /boot/<machine-id>/linux-cachyos/initramfs | grep katana-duel`. Roll back if needed.
- **Background only, no characters:** a script error is likely; look for `script`/`parse` lines in the preview log.
- **Splash does not appear:** `quiet splash` must be on the kernel command line and `/etc/plymouth/plymouthd.conf` must contain `Theme=katana-duel`.
- **Hash mismatch / boot error:** `./verify-boot-files.sh`, then `sudo limine-mkinitcpio`; if that fails, `./rollback.sh --restore-files`.

## Assets and licensing

The scripts and the theme script are released under the MIT License (see `LICENSE`). The artwork (background, heroine and enemy sprite sheets) was generated with Google Gemini and is **not** covered by that license. Check the terms that apply to AI-generated images before redistributing or using this commercially, and replace the artwork if needed.

## Disclaimer

This changes your initramfs and boot configuration. Read the scripts before running them, keep a way to boot a snapshot or live USB, and use at your own risk.
