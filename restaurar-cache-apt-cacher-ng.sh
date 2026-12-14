#!/bin/bash
# Restaura en /var/cache/apt-cacher-ng la cache incluida en esta copia.
# Acelera los builds y evita descargas repetidas. Uso: sudo ./restaurar-cache-apt-cacher-ng.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/apt-cacher-ng-cache"
DST=/var/cache/apt-cacher-ng

[ "$(id -u)" -eq 0 ] || { echo "Ejecuta con sudo: sudo $0"; exit 1; }
[ -d "$SRC" ] || { echo "ERROR: falta $SRC"; exit 1; }

if ! command -v apt-cacher-ng >/dev/null 2>&1; then
    echo "Instalando apt-cacher-ng..."
    apt-get update
    apt-get install -y apt-cacher-ng
fi

systemctl stop apt-cacher-ng 2>/dev/null || true
mkdir -p "$DST"
cp -a "$SRC"/. "$DST"/
chown -R apt-cacher-ng:apt-cacher-ng "$DST"
systemctl start apt-cacher-ng
sleep 2
if (exec 3<>/dev/tcp/127.0.0.1/3142) 2>/dev/null; then
    echo "OK: apt-cacher-ng escucha en 127.0.0.1:3142 con la cache restaurada"
else
    echo "AVISO: apt-cacher-ng no responde; revisa: systemctl status apt-cacher-ng"
fi
