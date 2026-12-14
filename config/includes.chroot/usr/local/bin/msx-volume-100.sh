#!/bin/bash
# Sube al 100% el mezclador del sistema (ALSA) y quita el silencio.
# Algunos portatiles arrancan con un nivel muy bajo y el kiosco no tiene
# control de volumen. openMSX conserva su propio volumen (75% por defecto).
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LANG=C

# Controles de reproduccion habituales (cambian segun la tarjeta de sonido)
CONTROLES=(Master "Master Mono" PCM Headphone Speaker "Internal Speaker" \
           Front Surround Center LFE)

if command -v amixer >/dev/null 2>&1; then
    # Tarjeta por defecto y, por si cambia el orden, todas las tarjetas
    for ctl in "${CONTROLES[@]}"; do
        amixer -q sset "$ctl" 100% unmute >/dev/null 2>&1 || true
        for card in /proc/asound/card[0-9]*; do
            [ -e "$card" ] || continue
            n=${card##*card}
            amixer -q -c "$n" sset "$ctl" 100% unmute >/dev/null 2>&1 || true
        done
    done
fi

# Si en el futuro se usa PulseAudio/PipeWire, tambien su volumen
if command -v pactl >/dev/null 2>&1; then
    pactl set-sink-mute @DEFAULT_SINK@ 0 >/dev/null 2>&1 || true
    pactl set-sink-volume @DEFAULT_SINK@ 100% >/dev/null 2>&1 || true
fi

exit 0
