#!/usr/bin/env bash
# dual-katana Plymouth mövzusu: iki mərhələli quraşdırma.
#   (standart mövzu: katana-duel)
#   ./install.sh stage      -> ehtiyat nüsxə + mövzu fayllarının kopyası (initramfs/konfiq DƏYİŞMİR)
#   ./install.sh activate   -> mövzunu seçir, limine-mkinitcpio ilə initramfs-i yenidən qurur, yoxlayır
# Əlavə: stage --reinstall  (yalnız dual-katana qovluğunu əvəz edir)
set -euo pipefail
THEME="${THEME:-katana-duel}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/theme/$THEME"; DEST="/usr/share/plymouth/themes/$THEME"
BK=/var/backups/plymouth-dual-katana; CONF=/etc/plymouth/plymouthd.conf
die(){ echo "XƏTA: $*" >&2; exit 1; }
[[ $EUID -ne 0 ]] || die "root kimi işlətməyin (sudo skriptin daxilindədir)"
for c in sudo plymouth-set-default-theme limine-mkinitcpio lsinitcpio b2sum python3; do command -v "$c" >/dev/null || die "$c tapılmadı"; done

latest(){ sudo cat "$BK/latest" 2>/dev/null || true; }

stage(){
  [[ -f $SRC/$THEME.script && -f $SRC/$THEME.plymouth ]] || die "mövzu mənbəsi tapılmadı: $SRC"
  [[ $(ls "$SRC"/hero-*.png "$SRC"/foe-*.png 2>/dev/null | wc -l) -eq 32 ]] || die "32 kadr (16 qız + 16 düşmən) gözlənilirdi"
  if [[ -e $DEST ]]; then
    [[ "${1:-}" == "--reinstall" ]] || die "$DEST artıq var. Əvəz etmək üçün: ./install.sh stage --reinstall"
    sudo rm -rf --one-file-system "$DEST"
  fi
  ts=$(date +%Y%m%d-%H%M%S); B="$BK/$ts"
  echo "== Ehtiyat nüsxə: $B"
  sudo install -d -m 700 "$B" "$B/boot" "$B/etc"
  prev=$(plymouth-set-default-theme 2>/dev/null || true)
  echo "PREV_THEME=$prev" | sudo tee "$B/manifest.env" >/dev/null
  sudo cp -a "$CONF" "$B/plymouthd.conf"
  sudo cp -a /etc/mkinitcpio.conf "$B/etc/"; sudo cp -a /etc/mkinitcpio.conf.d "$B/etc/" 2>/dev/null || true
  sudo cp -a /boot/limine.conf "$B/boot/limine.conf"
  files=$(sudo find /boot -maxdepth 3 -type f -name initramfs -not -path '*/limine_history/*' -printf '%P\n')
  [[ -n $files ]] || die "/boot altında initramfs tapılmadı"
  # shellcheck disable=SC2086
  sudo bash -c 'd=$1; shift; cd /boot && cp -a --parents "$@" "$d/boot/"' _ "$B" $files
  echo "$ts" | sudo tee "$BK/latest" >/dev/null
  echo "   əvvəlki mövzu: ${prev:-?}; saxlanan initramfs: $(echo $files | wc -w) fayl"
  echo "== Mövzu fayllarının kopyası: $DEST"
  sudo install -d -m 755 "$DEST"
  sudo install -m 644 "$SRC"/* "$DEST"/
  plymouth-set-default-theme --list | grep -x "$THEME" >/dev/null || die "mövzu siyahıda görünmür"
  echo "OK. Konfiq və initramfs dəyişməyib. Növbəti: ./test.sh, sonra TTY-dən ./preview.sh, sonra ./install.sh activate"
}

activate(){
  [[ -d $DEST ]] || die "əvvəlcə: ./install.sh stage"
  ts=$(latest); [[ -n $ts ]] || die "ehtiyat nüsxə tapılmadı"
  echo "== Başlanğıc yoxlama (limine hash-ləri)"
  "$HERE/verify-boot-files.sh" || echo "XƏBƏRDARLIQ: başlanğıcda uyğunsuzluq var; aşağıdakı yenidən qurma bunu düzəltməlidir."
  echo "== Mövzu seçilir (-R istifadə olunmur)"
  sudo plymouth-set-default-theme "$THEME"
  grep -q "^Theme=$THEME" "$CONF" || die "$CONF yenilənmədi"
  echo "== limine-mkinitcpio ilə initramfs yenidən qurulur"
  if ! sudo limine-mkinitcpio; then
    sudo install -m 644 "$BK/$ts/plymouthd.conf" "$CONF"
    die "yenidən qurma uğursuz oldu; mövzu konfiqi geri qaytarıldı. ./rollback.sh işlədin"
  fi
  echo "== Hash yoxlaması"
  "$HERE/verify-boot-files.sh" || die "limine.conf hash-ləri uyğun gəlmir. REBOOT ETMƏYİN. ./rollback.sh --restore-files işlədin"
  echo "== Mövzu initramfs daxilindədir?"
  fail=0
  for f in $(sudo find /boot -maxdepth 3 -type f -name initramfs -not -path '*/limine_history/*'); do
    n=$(sudo lsinitcpio "$f" 2>/dev/null | grep -c "usr/share/plymouth/themes/$THEME/" || true)
    s=$(sudo lsinitcpio "$f" 2>/dev/null | grep -c "$THEME.script" || true)
    echo "   $f: $n fayl, script=$s"
    [[ $n -ge $(ls "$SRC" | wc -l) && $s -ge 1 ]] || fail=1
  done
  [[ $fail -eq 0 ]] || die "mövzu initramfs-də tam deyil. REBOOT ETMƏYİN. ./rollback.sh işlədin"
  cat <<EOT

== Yekun yoxlama siyahısı
  [x] /usr/share/plymouth/themes/$THEME yaradıldı
  [x] $CONF: Theme=$THEME
  [x] initramfs limine-mkinitcpio ilə yenidən quruldu, limine.conf hash-ləri uyğundur
  [ ] Kernel parametrləri, Limine mövzusu/divar kağızı, KDE splash, NVIDIA: toxunulmayıb
  Ehtiyat nüsxə: $BK/$ts
  Geri qaytarmaq üçün: ./rollback.sh
EOT
}

case "${1:-}" in
  stage) shift; stage "$@";;
  activate) activate;;
  *) sed -n '2,6p' "${BASH_SOURCE[0]}"; exit 1;;
esac
