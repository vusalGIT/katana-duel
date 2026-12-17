#!/usr/bin/env bash
# Limine-in BLAKE2b yoxlaması: limine.conf-dakı hash-lər /boot-dakı real fayllarla üst-üstə düşürmü?
# Yalnız oxuyur. İstifadə: ./verify-boot-files.sh [--all]   (--all: snapshot/limine_history daxil)
set -uo pipefail
[[ $EUID -eq 0 ]] || exec sudo -- "$0" "$@"
CONF="${LIMINE_CONF:-/boot/limine.conf}"; BOOT=/boot
ALL=0; [[ "${1:-}" == "--all" ]] && ALL=1
[[ -r $CONF ]] || { echo "XƏTA: $CONF oxunmur"; exit 2; }
bad=0; ok=0
declare -A seen
while read -r path hash; do
  [[ -n ${seen[$path]:-} ]] && continue; seen[$path]=1
  [[ $ALL -eq 0 && $path == *limine_history* ]] && continue
  f="$BOOT$path"
  if [[ ! -f $f ]]; then echo "YOX      $path"; bad=$((bad+1)); continue; fi
  if [[ ${#hash} -ne 128 ]]; then echo "ATLANDI  $path (hash uzunluğu ${#hash})"; continue; fi
  real=$(b2sum "$f" | cut -d' ' -f1)
  if [[ $real == "$hash" ]]; then echo "OK       $path"; ok=$((ok+1)); else echo "UYĞUNSUZ $path"; bad=$((bad+1)); fi
done < <(sed -nE 's/^[[:space:]]*(module_path|path):[[:space:]]*boot\(\):(\/[^#]+)#([0-9a-f]+).*/\2 \3/p' "$CONF")
echo "Nəticə: $ok uyğun, $bad problem"
[[ $bad -eq 0 ]]
