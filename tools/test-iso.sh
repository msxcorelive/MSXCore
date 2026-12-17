#!/bin/bash
# Banco de pruebas con OCR: arranca la ISO en QEMU (bios|uefi) y lee la pantalla
set -uo pipefail

MODE="${1:-bios}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ISO="$ROOT/msxcore-live-amd64.iso"
OUT="$ROOT/.test/$MODE"

if [ "$MODE" = "stop" ]; then
    for d in "$ROOT/.test/bios" "$ROOT/.test/uefi"; do
        [ -f "$d/qemu.pid" ] && kill "$(cat "$d/qemu.pid")" 2>/dev/null
        rm -f "$d/qemu.pid"
    done
    echo "VMs detenidas"
    exit 0
fi

mkdir -p "$OUT"
rm -f "$OUT"/shot-*.ppm "$OUT"/shot-*.png "$OUT"/monitor.sock "$OUT/qemu.pid" "$OUT/serial.log" "$OUT/ocr.txt"

FW=""
if [ "$MODE" = "uefi" ]; then
    cp -f /usr/share/OVMF/OVMF_VARS_4M.fd "$OUT/OVMF_VARS.fd"
    FW="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=$OUT/OVMF_VARS.fd"
fi

qemu-system-x86_64 -m 2048 -smp 2 -accel tcg -cpu max $FW \
    -cdrom "$ISO" -boot d -vga std -display none \
    -monitor unix:"$OUT/monitor.sock",server,nowait \
    -serial file:"$OUT/serial.log" \
    -net none -no-reboot -daemonize -pidfile "$OUT/qemu.pid"

sleep 2
[ -f "$OUT/qemu.pid" ] || { echo "ERROR: QEMU no arranco"; exit 1; }
echo "QEMU $MODE PID $(cat "$OUT/qemu.pid")"

for i in $(seq 1 18); do
    sleep 10
    echo "screendump $OUT/shot-$i.ppm" | socat - UNIX-CONNECT:"$OUT/monitor.sock" >/dev/null 2>&1
    if [ -s "$OUT/shot-$i.ppm" ]; then
        convert "$OUT/shot-$i.ppm" -resize 1200x "$OUT/shot-$i.png" 2>/dev/null
        rm -f "$OUT/shot-$i.ppm"
        TXT=$(tesseract "$OUT/shot-$i.png" stdout 2>/dev/null | tr -s '\n ' ' ' | cut -c1-200)
        echo "[$i] $(date +%H:%M:%S) $TXT" >> "$OUT/ocr.txt"
        echo "[$i] $TXT"
    fi
    kill -0 "$(cat "$OUT/qemu.pid")" 2>/dev/null || { echo "VM termino en captura $i"; break; }
done
echo "--- fin prueba $MODE ---"
