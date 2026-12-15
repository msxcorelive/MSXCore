#!/bin/bash
# Arranca openMSX: MSX2 por defecto, menu F8 y fallback a C-BIOS
LOG="$HOME/openmsx.log"
exec >>"$LOG" 2>&1

say() {
    echo "$*"
    if [ -w /dev/ttyS0 ]; then echo "OPENMSX: $*" > /dev/ttyS0; fi
}

# El sistema al 100% (los portatiles suenan muy bajo); openMSX sigue a 75%
/usr/local/bin/msx-volume-100.sh || true

MENU="$HOME/.openMSX/share/scripts/msx_menu.tcl"

# Arranca en ventana y pasa a pantalla completa a los 5 s. Si se activa
# fullscreen antes de que la ventana/SDL este lista, la capa del MSX queda
# negra (comprobado en QEMU con llvmpipe); el cambio retardado equivale a F11.
launch() {
    if command -v glxinfo >/dev/null 2>&1 && glxinfo -B >/dev/null 2>&1; then
        openmsx -machine "$1" -command "set fullscreen off; set pause_on_lost_focus off; set scanline 0; after realtime 5 {set fullscreen on}; source $MENU"
    else
        LIBGL_ALWAYS_SOFTWARE=1 openmsx -machine "$1" -command "set fullscreen off; set pause_on_lost_focus off; set scanline 0; after realtime 5 {set fullscreen on}; source $MENU"
    fi
}

say "=== $(date '+%F %T') arrancando openMSX (DISPLAY=${DISPLAY:-?}) ==="
sleep 2
say "Maquina por defecto: MSX2 (Philips NMS 8250)"
launch MSX2_MSXCore
RC=$?
if [ "$RC" -ne 0 ]; then
    say "MSX2 no arranco (codigo $RC); usando C-BIOS"
    launch C-BIOS_MSX2
    RC=$?
fi
say "openMSX termino con codigo $RC"
sleep 3
exit $RC
