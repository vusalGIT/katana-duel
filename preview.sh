#!/usr/bin/env bash
# Rebootsuz canlı önbaxış. YALNIZ real TTY-dən (Ctrl+Alt+F3), Plasma sessiyasından yox.
# /etc/plymouth/plymouthd.conf faylına toxunulmur: müvəqqəti fayl bind-mount edilir, çıxışda ayrılır.
# İstifadə: ./preview.sh [saniyə=15]   (əvvəlcə ./install.sh stage lazımdır)
set -uo pipefail
T="${THEME:-katana-duel}"; SECS="${1:-15}"; LOG=/tmp/plymouth-preview.log
die(){ echo "XƏTA: $*" >&2; exit 1; }
[[ -d /usr/share/plymouth/themes/$T ]] || die "əvvəlcə ./install.sh stage"
[[ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" && "$(tty)" == /dev/tty[0-9]* ]] || die "bunu qrafik sessiyadan yox, TTY-dən işlədin (Ctrl+Alt+F3)"
pgrep -x plymouthd >/dev/null && die "plymouthd artıq işləyir"
sudo -v || exit 1
TMP=$(mktemp); printf '[Daemon]\nTheme=%s\nShowDelay=0\nDeviceTimeout=8\n' "$T" > "$TMP"; chmod 644 "$TMP"
cleanup(){ sudo plymouth quit 2>/dev/null; sleep 1; sudo pkill -x plymouthd 2>/dev/null; sudo umount /etc/plymouth/plymouthd.conf 2>/dev/null; rm -f "$TMP"; }
trap cleanup EXIT INT TERM
sudo rm -f "$LOG"
sudo mount --bind "$TMP" /etc/plymouth/plymouthd.conf || die "bind-mount alınmadı"
sudo plymouthd --mode=boot --debug --debug-file="$LOG" --tty="$(tty)" || die "plymouthd başlamadı"
sudo plymouth --show-splash
echo "Önbaxış $SECS saniyə (progress real boot-a bağlı olmadığı üçün ilkin 'shimmer' və ya təxmini irəliləmə görünə bilər)..."
sleep "$SECS"
cleanup; trap - EXIT
echo "--- log (xəta/script sətirləri):"; sudo grep -iE 'error|fail|script|undefined|parse' "$LOG" | tail -20 || true
echo "Tam log: $LOG"
