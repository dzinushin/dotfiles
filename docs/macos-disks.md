# Внешние носители на macOS: шпаргалка

Флешки, внешние диски, карты памяти: посмотреть, отформатировать, записать образ, извлечь. Проверено на macOS 27.3.

**Главное правило:** `diskutil eraseDisk` и `dd` ничего не переспрашивают. Номер диска меняется при каждом подключении,
поэтому перед стиранием всегда `diskutil list external physical` и сверка модели и размера. В командах ниже `diskN` —
намеренно нерабочее имя: подставь свой номер.

## Что подключено

| Команда | Что покажет |
|---|---|
| `diskutil list external physical` | внешние диски и их разделы; без `physical` попадут и подключённые `.dmg` |
| `diskutil info diskN` | модель, размер, шина, доступна ли запись |
| `diskutil info diskNs1` | файловая система раздела, метка, куда смонтирован |
| `df -h /Volumes/*` | сколько места занято |
| `system_profiler SPUSBHostDataType` | все USB-устройства и скорость подключения (`Link Speed`) |

- `disk5` — весь диск, `disk5s1` — его первый раздел.
- `/dev/rdisk5` — тот же диск без буфера: для `dd` он намного быстрее.
- У диска с APFS два номера: физический (`disk4`) и контейнер (`disk6`), тома лежат в контейнере. Стирать — физический.

## Подключить и извлечь

| Команда | Что делает |
|---|---|
| `diskutil mount diskNs1` | смонтировать раздел в `/Volumes/<метка>` |
| `diskutil mount readOnly diskNs1` | то же, только для чтения: для чужих и подозрительных носителей |
| `diskutil unmount diskNs1` | размонтировать один раздел |
| `diskutil unmountDisk diskN` | размонтировать все разделы, диск остаётся виден: нужно перед `dd` |
| `diskutil eject diskN` | извлечь, после этого можно вынимать |

**«Failed to unmount: dissented by PID …»** — диск занят, и PID программы указан прямо в ошибке. Все, кто его держит:
`lsof +f -- /Volumes/<метка>`. Часто это терминал, который стоит в каталоге на флешке. `diskutil unmountDisk force diskN` —
крайний случай: несохранённое пропадёт.

## Отформатировать

**Стирает весь диск.**

```bash
diskutil list external physical
diskutil eraseDisk ExFAT MYUSB GPT diskN
```

| Формат | Когда | Команда |
|---|---|---|
| ExFAT | обмен между macOS, Windows и Linux — выбор по умолчанию | `eraseDisk ExFAT MYUSB GPT diskN` |
| FAT32 | старая техника, обновление BIOS; файл не больше 4 ГБ | `eraseDisk FAT32 MYUSB MBR diskN` |
| APFS | только маки | `eraseDisk APFS MyDisk GPT diskN` |

- Метка для FAT32 — до 11 символов, заглавными.
- Флешку после установочного образа Linux возвращает в обычный вид та же `eraseDisk`.
- Все форматы — `diskutil listFilesystems`. ext4 macOS не читает и не создаёт, NTFS обычно только читает.

## Записать образ (ISO) на флешку

**Стирает весь диск.**

```bash
ISO="$HOME/Downloads/image.iso"

shasum -a 256 "$ISO"                       # сравнить с SHA256SUMS на сайте
diskutil list external physical            # найти номер флешки
diskutil unmountDisk diskN
sudo dd if="$ISO" of=/dev/rdiskN bs=4m status=progress
sudo cmp -n "$(stat -f %z "$ISO")" "$ISO" /dev/diskN && echo OK
diskutil eject diskN
```

- **`$HOME`, а не `~`:** в `if=~/…` zsh тильду не раскрывает, будет `No such file or directory`.
- **`Resource busy`** — забыт `unmountDisk`.
- **«Диск не читается»** после записи — норма для образов Linux. «Игнорировать», а не «Инициализировать».

## Какой образ на флешке

Метку образа видно, даже если macOS раздел не монтирует:

```bash
sudo dd if=/dev/diskN bs=2048 skip=16 count=1 2>/dev/null | strings -n 4 | head -3
```

То же для файла — `if="$ISO"` без `sudo`. Список файлов внутри ISO — `bsdtar -tf "$ISO"`.

## Снять копию флешки

```bash
diskutil unmountDisk diskN
sudo dd if=/dev/rdiskN of="$HOME/usb-backup.img" bs=4m status=progress
sudo chown "$USER" "$HOME/usb-backup.img"
```

Файл займёт столько же, сколько вся флешка, даже если она почти пустая.

## Проверить и починить

| Команда | Что делает |
|---|---|
| `diskutil verifyVolume diskNs1` | проверить файловую систему раздела |
| `diskutil repairVolume diskNs1` | починить её; сначала скопировать важное |
