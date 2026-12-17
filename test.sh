#!/usr/bin/env bash
# Rebootsuz statik yoxlama. İstifadə: [THEME=ad] ./test.sh [--initramfs]
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; T="${THEME:-katana-duel}"; SRC="$HERE/theme/$T"; DEST=/usr/share/plymouth/themes/$T
fails=0; chk(){ if eval "$2"; then echo "OK    $1"; else echo "XƏTA  $1"; fails=$((fails+1)); fi; }
echo "Mövzu: $T"
chk ".plymouth və .script var" "[[ -f $SRC/$T.plymouth && -f $SRC/$T.script ]]"
missing=0; for f in $(grep -oE '(Image|Image\.Text)\("[^"]+\.png"\)' "$SRC/$T.script" | grep -oE '[A-Za-z0-9_-]+\.png' | sort -u); do [[ -f $SRC/$f ]] || { echo "      çatışmır: $f"; missing=1; }; done
chk "skriptdə istinad olunan bütün PNG-lər mövcuddur" "[[ $missing -eq 0 ]]"
python3 - "$SRC" <<'PY' && echo "OK    PNG-lər oxunur; hero/foe: 16 kadr, eyni ölçü, RGBA" || { echo "XƏTA  PNG yoxlaması"; fails=$((fails+1)); }
import sys; from pathlib import Path; from PIL import Image
d=Path(sys.argv[1])
for pre in ("hero","foe","frame"):
    fr=sorted(d.glob(pre+"-*.png"))
    if fr:
        sizes={Image.open(p).size for p in fr}; modes={Image.open(p).mode for p in fr}
        assert len(fr)==16 and len(sizes)==1 and modes=={"RGBA"}, (pre,len(fr),sizes,modes)
for p in d.glob("*.png"): Image.open(p).load()
PY
chk ".plymouth: ModuleName=script" "grep -q '^ModuleName=script' $SRC/$T.plymouth"
chk ".plymouth: yollar $DEST-ə işarə edir" "grep -q 'ImageDir=$DEST' $SRC/$T.plymouth && grep -q 'ScriptFile=$DEST/$T.script' $SRC/$T.plymouth"
python3 - "$SRC/$T.script" <<'PY' && echo "OK    script: mötərizələr balanslıdır, callback-lər var" || { echo "XƏTA  script strukturu"; fails=$((fails+1)); }
import re,sys
s=re.sub(r'#.*','',open(sys.argv[1]).read()); s=re.sub(r'"[^"]*"','""',s)
for a,b in ("{}","()","[]"): assert s.count(a)==s.count(b),(a,b)
for n in ("SetRefreshFunction","SetBootProgressFunction","SetQuitFunction","SetDisplayPasswordFunction","SetDisplayNormalFunction","SetMessageFunction"): assert n in s, n
PY
if [[ -d $DEST ]]; then
  chk "quraşdırılmış surət mənbə ilə eynidir" "diff -rq $SRC $DEST >/dev/null"
  chk "plymouth-set-default-theme --list siyahısında var" "plymouth-set-default-theme --list | grep -x $T >/dev/null"
  echo "      aktiv mövzu: $(plymouth-set-default-theme)"
fi
if [[ "$*" == *--initramfs* ]]; then
  for f in $(sudo find /boot -maxdepth 3 -type f -name initramfs -not -path '*/limine_history/*'); do
    n=$(sudo lsinitcpio "$f" 2>/dev/null | grep -c "themes/$T/" || true); echo "      $f: $n fayl"
  done
  "$HERE/verify-boot-files.sh" || fails=$((fails+1))
fi
echo; [[ $fails -eq 0 ]] && echo "HAMISI OK" || { echo "$fails problem"; exit 1; }
