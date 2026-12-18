#!/usr/bin/env bash
# Vapa Linux: первая экспериментальная конфигурация Debian Live.
set -euo pipefail

# Проверяем наличие live-build. Скрипт настройки запускается без sudo.
if ! command -v lb >/dev/null; then
    printf '%s\n' 'Установи live-build: sudo apt update && sudo apt install live-build'
    exit 1
fi
if [[ $EUID -eq 0 ]]; then
    printf '%s\n' 'Запусти этот скрипт обычным пользователем, без sudo.' >&2
    exit 1
fi

# Создаём новый каталог, никогда не перезаписывая старый проект.
project="${1:-vapa-linux}"
mkdir -- "$project"
cd -- "$project"

# Настраиваем Debian 13 amd64 и гибридный ISO (USB/DVD).
lb config \
    --mode debian \
    --distribution trixie \
    --architectures amd64 \
    --binary-images iso-hybrid \
    --archive-areas "main contrib non-free non-free-firmware" \
    --firmware-chroot true \
    --debian-installer live \
    --image-name vapa-linux \
    --iso-volume "VAPA_LINUX" \
    --iso-publisher "Blue Hat"

# Временный XFCE и штатный графический установщик Debian.
mkdir -p config/package-lists config/hooks/live
cat > config/package-lists/vapa.list.chroot <<'PACKAGES'
live-task-xfce
calamares
calamares-settings-debian
PACKAGES

# Calamares заново формирует sources.list установленной ОС.
# Сохраняем дополнительный набор компонентов и после установки.
cat > config/hooks/live/0900-vapa-apt.hook.chroot <<'HOOK'
#!/bin/sh
set -eu
helper=/usr/share/calamares/helpers/calamares-sources-final
if grep -q 'main contrib non-free non-free-firmware' "$helper"; then
    exit 0
fi
grep -q 'main non-free-firmware' "$helper"
sed -i 's/main non-free-firmware/main contrib non-free non-free-firmware/g' "$helper"
HOOK
chmod +x config/hooks/live/0900-vapa-apt.hook.chroot

printf '\n%s\n' 'Конфигурация Vapa Linux готова. Для запуска сборки:'
printf 'cd %q\nsudo lb build\n' "$PWD"
