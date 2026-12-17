#!/usr/bin/env bash
# Əvvəlki Plymouth mövzusunu və konfiqi bərpa edir.
#   ./rollback.sh                    -> plymouthd.conf bərpa + limine-mkinitcpio ilə yenidən qurma + yoxlama
#   ./rollback.sh --remove-theme     -> əlavə olaraq /usr/share/plymouth/themes/dual-katana silinir
#   ./rollback.sh --restore-files    -> yenidən qurma OLMADAN saxlanmış initramfs + limine.conf geri qoyulur (təcili)
#   ./rollback.sh --backup <id|yol>  -> konkret ehtiyat nüsxə (standart: sonuncu)
set -euo pipefail
THEME="${THEME:-katana-duel}"; BK=/var/backups/plymouth-dual-katana; CONF=/etc/plymouth/plymouthd.conf
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
die(){ echo "XƏTA: $*" >&2; exit 1; }
[[ $EUID -ne 0 ]] || die "root kimi işlətməyin"
REMOVE=0; RESTORE=0; ID=""
while [[ $# -gt 0 ]]; do case "$1" in
  --remove-theme) REMOVE=1;; --restore-files) RESTORE=1;; --backup) ID="$2"; shift;; *) die "naməlum: $1";; esac; shift; done
[[ -n $ID ]] || ID=$(sudo cat "$BK/latest" 2>/dev/null) || true
[[ -n $ID ]] || die "ehtiyat nüsxə tapılmadı"
B="$ID"; [[ -d $B ]] || B="$BK/$ID"
sudo test -d "$B" || die "ehtiyat nüsxə yoxdur: $B"
echo "== Ehtiyat nüsxə: $B"
sudo install -m 644 -o root -g root "$B/plymouthd.conf" "$CONF"
echo "   $CONF bərpa olundu; aktiv mövzu: $(plymouth-set-default-theme)"
if [[ $RESTORE -eq 1 ]]; then
  read -r -p "Saxlanmış initramfs və limine.conf geri qoyulsun? Kernel yenilənibsə yeni giriş itə bilər. [y/N] " a
  [[ $a == y || $a == Y ]] || die "ləğv edildi"
  sudo bash -c 'cd "$1/boot" && cp -a --parents $(find . -type f -name initramfs -printf "%P\n") /boot/ && cp -a limine.conf /boot/limine.conf' _ "$B"
else
  sudo limine-mkinitcpio
fi
"$HERE/verify-boot-files.sh" || die "hash uyğunsuzluğu var. REBOOT ETMƏYİN; ./rollback.sh --restore-files sınayın"
for f in $(sudo find /boot -maxdepth 3 -type f -name initramfs -not -path '*/limine_history/*'); do
  n=$(sudo lsinitcpio "$f" 2>/dev/null | grep -c "themes/$THEME/" || true); echo "   $f: $THEME faylları=$n (0 gözlənilir)"
done
if [[ $REMOVE -eq 1 ]]; then sudo rm -rf --one-file-system "/usr/share/plymouth/themes/$THEME"; echo "   mövzu qovluğu silindi"; fi
echo "OK. Mövzu: $(plymouth-set-default-theme)"
