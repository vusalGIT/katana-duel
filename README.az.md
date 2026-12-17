# Katana Duel: CachyOS Plymouth mövzusu (Azərbaycanca; ingiliscə: README.md)

Aylı qala həyətində qız ilə kölgə samuray döyüşür. Qız və düşmən 16 kadrlıq animasiya ilə sinxron işləyir. Düşmən ölür, külə çevrilir və yeni dövrdə təzədən çıxır. Fonda düşən ləçəklər və aşağıda progress bar var.

## Quraşdırma ardıcıllığı
1. `./verify-boot-files.sh` və `./test.sh`: yalnız oxuyur / statik yoxlama.
2. `./install.sh stage`: ehtiyat nüsxə (`/var/backups/plymouth-dual-katana/`) və fayl kopyası. Konfiq və initramfs dəyişmir.
3. TTY-dən (Ctrl+Alt+F3) `./preview.sh 20`: canlı önbaxış.
4. `./install.sh activate`: mövzunu seçir (`-R` olmadan), `limine-mkinitcpio` ilə initramfs-i yenidən qurur, Limine hash-lərini və initramfs məzmununu yoxlayır.
5. Hər şey OK-dirsə reboot.

Geri qaytarma: `./rollback.sh` (əlavə: `--remove-theme`; təcili: `--restore-files`). Limine-nin Snapshots girişləri toxunulmazdır.

## Progress bar
`Plymouth.SetBootProgressFunction` dəyərini göstərir. Bu, əvvəlki boot müddətlərindən çıxarılan **təxmindir**, ölçülmüş faiz deyil. Faiz yazılmır. İlk 1-2 boot-da dəqiqlik aşağı ola bilər. Progress gəlməyəndə (və ya shutdown/reboot rejimində) bar "shimmer" göstərir. Animasiya progress-dən asılı deyil.

## Animasiya sürəti
Plymouth-da saat API-si yoxdur, ona görə skript Plymouth-un öz keçən-vaxt dəyərindən refresh tezliyini ilk 1-2 saniyədə ölçür və kadr sürətini `TARGET_FPS`-ə (standart 7) uyğunlaşdırır. Çox sürətli/yavaşdırsa, `katana-duel.script`-in başında `TARGET_FPS`-i dəyişin.

## Tənzimləmə (`katana-duel.script`-in başı)
`TARGET_FPS`, `HERO_X_FRAC`/`FOE_X_FRAC` (personajların yeri), `BASE_Y_FRAC` (yer xətti), `EFFECTS=0` (ləçəkləri söndürür), `BAR_*`.
Dəyişiklikdən sonra: `./install.sh stage --reinstall`, sonra `./install.sh activate`.

## Aktivləri yenidən qurmaq (ixtiyari; numpy + Pillow lazımdır)
```
python3 tools/build_duel.py --bg fon.jpg --hero qiz-sheet.jpg --foe dusmen-sheet.jpg --out theme/katana-duel
```
Sheet-lər 4×4 və düz yaşıl fonda olmalıdır. Düşmən səhv tərəfə baxırsa `--flip-foe` əlavə edin.

## Problemlər
- **Qara ekran:** `./preview.sh` işlədin və `/tmp/plymouth-preview.log`-a baxın. Preview işləyirsə, problem initramfs-dədir: `sudo lsinitcpio /boot/<machine-id>/linux-cachyos/initramfs | grep katana-duel`. Təcili: `./rollback.sh`.
- **Animasiya yoxdur, yalnız fon:** `katana-duel.script` xətası ola bilər; log-da `script`/`parse` sətirlərinə baxın.
- **Plymouth görünmür:** `/proc/cmdline` içində `quiet splash` olmalıdır (sizdə var); `/etc/plymouth/plymouthd.conf` içində `Theme=katana-duel` olmalıdır.
- **Hash xətası:** `./verify-boot-files.sh`. Uyğunsuzluq varsa `sudo limine-mkinitcpio`, olmadısa `./rollback.sh --restore-files`.
