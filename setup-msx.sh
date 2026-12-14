#!/bin/bash
# Genera el proyecto live-build "MSXCore Live" (idempotente)
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

PROJ="$(cd "$(dirname "$0")" && pwd)"

# apt-cacher-ng en 127.0.0.1:3142 es opcional: si no esta escuchando (CI,
# contenedor, otra maquina) se usan los mirrors directos de Debian.
if (exec 3<>/dev/tcp/127.0.0.1/3142) 2>/dev/null; then
    DEBIAN_MIRROR="http://127.0.0.1:3142/deb.debian.org/debian"
    APT_PROXY='Acquire::http::Proxy "http://127.0.0.1:3142";
Acquire::https::Proxy "http://127.0.0.1:3142";'
else
    DEBIAN_MIRROR="http://deb.debian.org/debian"
    APT_PROXY=""
fi

echo "[1/6] Dependencias de compilacion..."
apt-get update -qq
# NOTA: live-build se instala aparte desde Debian (paquete 1:20250505+deb13u1);
# el de Ubuntu no soporta UEFI.
apt-get install -y -qq --no-install-recommends \
  debootstrap xorriso squashfs-tools isolinux syslinux-common syslinux-utils \
  mtools dosfstools grub-pc-bin grub-efi-amd64-bin librsvg2-bin \
  qemu-system-x86 ovmf socat imagemagick \
  debian-archive-keyring ca-certificates

# El live-build de Ubuntu no soporta UEFI: usar el de Debian 13
if ! lb --version 2>/dev/null | grep -q deb13; then
    echo "Instalando live-build de Debian 13..."
    systemctl enable --now apt-cacher-ng 2>/dev/null || true
    curl -fsSL -o /tmp/live-build.deb \
      "$DEBIAN_MIRROR/pool/main/l/live-build/live-build_20250505+deb13u1_all.deb"
    apt-get remove -y -qq live-build 2>/dev/null || true
    dpkg -i /tmp/live-build.deb
fi

echo "[2/6] Estructura del proyecto..."
mkdir -p "$PROJ"/config/package-lists
mkdir -p "$PROJ"/config/apt

# apt del build a traves de apt-cacher-ng cuando esta disponible. live-build
# copia este fichero al chroot y lo elimina antes de empaquetar, asi que la
# imagen final conserva los mirrors reales. Evita descargar dos veces los
# mismos .deb e indices.
cat > "$PROJ"/config/apt/apt.conf <<EOF
${APT_PROXY}
Acquire::Languages "none";
Acquire::Retries "5";
Acquire::http::Timeout "30";
EOF
mkdir -p "$PROJ"/config/includes.chroot/etc/systemd/system/getty@tty1.service.d
mkdir -p "$PROJ"/config/includes.chroot/etc/X11
mkdir -p "$PROJ"/config/includes.chroot/etc/default
mkdir -p "$PROJ"/config/includes.chroot/home/msx/.config/openbox
mkdir -p "$PROJ"/config/includes.chroot/home/msx/.local/bin
mkdir -p "$PROJ"/config/hooks/live
mkdir -p "$PROJ"/config/includes.chroot/usr/local/bin
rm -rf "$PROJ"/config/includes.chroot/etc/systemd/system/getty@tty1.service.d

echo "[3/6] Lista de paquetes..."
cat > "$PROJ"/config/package-lists/msx.list.chroot <<'EOF'
systemd-sysv
udev
dbus
console-setup
keyboard-configuration
locales
ca-certificates
sudo
alsa-utils
pciutils
libusb-1.0-0
xserver-xorg-core
xserver-xorg-legacy
xserver-xorg-input-libinput
xserver-xorg-video-intel
xserver-xorg-video-ati
xserver-xorg-video-nouveau
xserver-xorg-video-vesa
xserver-xorg-video-fbdev
libgl1-mesa-dri
mesa-utils
xinit
xauth
x11-xserver-utils
openbox
python3-xdg
unclutter
fonts-dejavu-core
cbios
libasound2t64
alsa-ucm-conf
alsa-topology-conf
libgl1
libglew2.2
libogg0
libpng16-16t64
libsdl2-2.0-0
libsdl2-ttf-2.0-0
libtcl8.6
libtheora0
libvorbis0a
firmware-linux
firmware-sof-signed
alsa-firmware-loaders
firmware-amd-graphics
firmware-iwlwifi
firmware-atheros
firmware-brcm80211
firmware-realtek
firmware-misc-nonfree
intel-microcode
amd64-microcode
EOF

echo "[4/6] Configuracion del sistema (includes)..."
# Autoarranque: 5 s en el menu syslinux (BIOS) y en GRUB (UEFI)
mkdir -p "$PROJ"/config/bootloaders/isolinux "$PROJ"/config/bootloaders/grub-pc
printf 'include menu.cfg\ndefault menu.c32\nprompt 0\ntimeout 50\n' \
    > "$PROJ"/config/bootloaders/isolinux/isolinux.cfg
cat > "$PROJ"/config/bootloaders/grub-pc/config.cfg <<'EOF'
set timeout=5
set default=0

# Menu de texto tradicional de GRUB: sin tema, fondo ni pitido
terminal_output console
EOF

# Menu de texto de syslinux (BIOS), sin splash grafico
mkdir -p "$PROJ"/config/includes.binary/isolinux
cp /usr/lib/syslinux/modules/bios/menu.c32 \
   "$PROJ"/config/includes.binary/isolinux/menu.c32

cat > "$PROJ"/config/includes.chroot/usr/local/bin/msx-kiosk-start <<'WRAP'
#!/bin/sh
# Lanza la sesion grafica del kiosco y registra la salida en la consola serie
LOG=/dev/ttyS0
[ -w "$LOG" ] || LOG=/dev/null
exec >>"$LOG" 2>&1
echo "KIOSK: iniciando startx $(date '+%F %T')"
exec /usr/bin/startx /usr/bin/openbox-session -- :0 vt1 -keeptty -nolisten tcp
WRAP
chmod +x "$PROJ"/config/includes.chroot/usr/local/bin/msx-kiosk-start

cat > "$PROJ"/config/includes.chroot/etc/systemd/system/msx-kiosk.service <<'EOF'
[Unit]
Description=MSX kiosk (Xorg + openbox + openMSX)
After=systemd-user-sessions.service systemd-logind.service
Conflicts=getty@tty1.service
Before=getty@tty1.service

[Service]
Type=simple
User=msx
Environment=HOME=/home/msx
Environment=XDG_SESSION_TYPE=x11
WorkingDirectory=/home/msx
ExecStart=/usr/local/bin/msx-kiosk-start
StandardInput=tty
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

cat > "$PROJ"/config/includes.chroot/etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="us"
XKBVARIANT="intl"
XKBOPTIONS=""
BACKSPACE="guess"
EOF

# Misma distribucion para Xorg. Sin este fichero X usaria el layout por
# defecto (us simple); con el, Xorg y la consola coinciden en "English (US,
# intl., with dead keys)".
mkdir -p "$PROJ"/config/includes.chroot/etc/X11/xorg.conf.d
cat > "$PROJ"/config/includes.chroot/etc/X11/xorg.conf.d/00-keyboard.conf <<'EOF'
Section "InputClass"
    Identifier "system-keyboard"
    MatchIsKeyboard "on"
    Option "XkbModel" "pc105"
    Option "XkbLayout" "us"
    Option "XkbVariant" "intl"
    Option "XkbOptions" ""
EndSection
EOF

cat > "$PROJ"/config/includes.chroot/etc/default/locale <<'EOF'
LANG=es_ES.UTF-8
LANGUAGE=es_ES:es
EOF

cat > "$PROJ"/config/includes.chroot/etc/locale.gen <<'EOF'
es_ES.UTF-8 UTF-8
en_US.UTF-8 UTF-8
EOF

cat > "$PROJ"/config/includes.chroot/etc/timezone <<'EOF'
America/Caracas
EOF

cat > "$PROJ"/config/includes.chroot/etc/hostname <<'EOF'
MSXCORE
EOF

cat > "$PROJ"/config/includes.chroot/etc/hosts <<'EOF'
127.0.0.1 localhost
127.0.1.1 MSXCORE
EOF

cat > "$PROJ"/config/includes.chroot/etc/X11/Xwrapper.config <<'EOF'
allowed_users=anybody
needs_root_rights=yes
EOF

# El montaje de MSXMEDIA lo hace udev al detectar la particion (ver regla)
rm -f "$PROJ"/config/includes.chroot/etc/fstab

cat > "$PROJ"/config/includes.chroot/home/msx/.bash_profile <<'EOF'
# Perfil de arranque del kiosco MSX
[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"
if [ -z "${DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx
fi
EOF

cat > "$PROJ"/config/includes.chroot/home/msx/.xinitrc <<'EOF'
#!/bin/sh
# Sesion grafica minima: solo openbox + openMSX
xset s off || true
xset -dpms || true
xset s noblank || true
exec openbox-session
EOF

cat > "$PROJ"/config/includes.chroot/home/msx/.config/openbox/autostart <<'EOF'
xset s off -dpms
unclutter -idle 1 -root &
/home/msx/.local/bin/start-openmsx.sh &
EOF

cat > "$PROJ"/config/includes.chroot/usr/local/bin/msx-volume-100.sh <<'EOF'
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
EOF
chmod +x "$PROJ"/config/includes.chroot/usr/local/bin/msx-volume-100.sh

# Memorias USB conectadas con el sistema ya arrancado: se montan como una
# carpeta mas dentro de msx-media, con el nombre de su etiqueta.
mkdir -p "$PROJ"/config/includes.chroot/usr/local/bin
cp "$PROJ"/assets/usb/msx-usb-mount "$PROJ"/config/includes.chroot/usr/local/bin/
cp "$PROJ"/assets/usb/msx-usb-umount "$PROJ"/config/includes.chroot/usr/local/bin/
cp "$PROJ"/assets/usb/msx-usb-clean "$PROJ"/config/includes.chroot/usr/local/bin/
chmod +x "$PROJ"/config/includes.chroot/usr/local/bin/msx-usb-mount \
         "$PROJ"/config/includes.chroot/usr/local/bin/msx-usb-umount \
         "$PROJ"/config/includes.chroot/usr/local/bin/msx-usb-clean

# Limpieza al arrancar: borra las carpetas vacias que dejan las memorias USB
# montadas en ejecuciones anteriores. Conserva ROM/CAS/DSK/UTILES, las que son
# punto de montaje activo y las que tienen contenido.
cp "$PROJ"/assets/usb/msx-media-cleanup "$PROJ"/config/includes.chroot/usr/local/bin/
chmod +x "$PROJ"/config/includes.chroot/usr/local/bin/msx-media-cleanup

mkdir -p "$PROJ"/config/includes.chroot/etc/systemd/system/multi-user.target.wants
cat > "$PROJ"/config/includes.chroot/etc/systemd/system/msx-media-cleanup.service <<'SVC_EOF'
[Unit]
Description=MSXCore Live: limpia carpetas residuales en MSXMEDIA
After=local-fs.target
DefaultDependencies=no

[Service]
Type=oneshot
ExecStart=/usr/local/bin/msx-media-cleanup
StandardOutput=journal
StandardError=journal
TimeoutSec=180

[Install]
WantedBy=multi-user.target
SVC_EOF
ln -sf /etc/systemd/system/msx-media-cleanup.service \
    "$PROJ"/config/includes.chroot/etc/systemd/system/multi-user.target.wants/msx-media-cleanup.service

cat > "$PROJ"/config/includes.chroot/home/msx/.local/bin/start-openmsx.sh <<'EOF'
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
        openmsx -machine "$1" -command "set fullscreen off; set pause_on_lost_focus off; after realtime 5 {set fullscreen on}; source $MENU"
    else
        LIBGL_ALWAYS_SOFTWARE=1 openmsx -machine "$1" -command "set fullscreen off; set pause_on_lost_focus off; after realtime 5 {set fullscreen on}; source $MENU"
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
EOF
chmod +x "$PROJ"/config/includes.chroot/home/msx/.local/bin/start-openmsx.sh
chmod +x "$PROJ"/config/includes.chroot/home/msx/.xinitrc

# ROMs, perfiles de maquina, menu F8, reglas udev y menu syslinux
# Se borran los destinos para no arrastrar ficheros de builds anteriores
# (p. ej. FMPAC.ROM o MSXDOS2.ROM, que ya no deben incluirse).
rm -rf "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/systemroms
rm -rf "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/machines
rm -rf "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/scripts
mkdir -p "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/systemroms
mkdir -p "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/machines
mkdir -p "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/scripts
mkdir -p "$PROJ"/config/includes.chroot/home/msx/.openMSX/screenshots
rm -rf "$PROJ"/config/includes.chroot/home/msx/.openmsx
rm -rf "$PROJ"/config/includes.chroot/home/msx/msx-media
mkdir -p "$PROJ"/config/includes.chroot/home/msx/msx-media
cp "$PROJ"/assets/systemroms/*.ROM "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/systemroms/
cp "$PROJ"/assets/machines/*.xml "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/machines/
cp "$PROJ"/assets/scripts/msx_menu.tcl "$PROJ"/config/includes.chroot/home/msx/.openMSX/share/scripts/
rm -rf "$PROJ"/config/includes.chroot/home/msx/.openMSX/persistent
chown -R 1000:1000 "$PROJ"/config/includes.chroot/home/msx

mkdir -p "$PROJ"/config/includes.chroot/etc/udev/rules.d
cp "$PROJ"/assets/udev/99-usb-automount.rules "$PROJ"/config/includes.chroot/etc/udev/rules.d/

mkdir -p "$PROJ"/config/bootloaders/syslinux_common
cp "$PROJ"/assets/bootloaders/live.cfg.in "$PROJ"/config/bootloaders/syslinux_common/live.cfg.in

# openMSX 19.1: trixie solo empaqueta la 20, asi que se instalan los .deb
# de Ubuntu 24.04 "noble" (compilados para libc6 >= 2.38, libasound2t64 y
# libpng16-16t64, que trixie ya tiene). El resto de la distro no cambia.
rm -f "$PROJ"/config/hooks/live/0050-openmsx19.hook.chroot
rm -rf "$PROJ"/config/includes.chroot/opt/openmsx19
mkdir -p "$PROJ"/config/includes.chroot/opt/openmsx19
cp "$PROJ"/vendor/openmsx19/openmsx-data_*.deb \
   "$PROJ"/vendor/openmsx19/openmsx_*.deb \
   "$PROJ"/config/includes.chroot/opt/openmsx19/

echo "[5/6] Hook de configuracion en el chroot..."
# Instalacion de openMSX 19.1 (se ejecuta antes del hook 0100)
cat > "$PROJ"/config/hooks/live/0051-openmsx19.hook.chroot <<'EOF'
#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

cd /opt/openmsx19
dpkg -i ./openmsx-data_*.deb ./openmsx_*.deb

VERSION=$(dpkg-query -W -f='${Version}' openmsx)
echo "openMSX instalado: $VERSION"
case "$VERSION" in
    19.*) ;;
    *) echo "ERROR: se esperaba openMSX 19.x y hay $VERSION" >&2; exit 1 ;;
esac

# Los .deb no se quedan en la imagen final
cd /
rm -rf /opt/openmsx19
EOF
chmod +x "$PROJ"/config/hooks/live/0051-openmsx19.hook.chroot

# lsusb (usbutils): el espejo local no puede descargarlo, se instala desde el
# .deb vendorizado con un hook propio (ya con libusb-1.0-0 en el chroot).
rm -rf "$PROJ"/config/includes.chroot/opt/lsusb
mkdir -p "$PROJ"/config/includes.chroot/opt/lsusb
cp "$PROJ"/vendor/usbutils/usbutils_*.deb "$PROJ"/config/includes.chroot/opt/lsusb/
cat > "$PROJ"/config/hooks/live/0052-usbutils.hook.chroot <<'EOF'
#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

cd /opt/lsusb
dpkg -i ./usbutils_*.deb

command -v lsusb >/dev/null || { echo "ERROR: lsusb no quedo instalado" >&2; exit 1; }

# El .deb no se queda en la imagen final
cd /
rm -rf /opt/lsusb
EOF
chmod +x "$PROJ"/config/hooks/live/0052-usbutils.hook.chroot

cat > "$PROJ"/config/hooks/live/0100-msx.hook.chroot <<'EOF'
#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

# Usuario del kiosco
if ! id -u msx >/dev/null 2>&1; then
    useradd -m -s /bin/bash msx
fi
for g in audio video input plugdev netdev cdrom dialout; do
    getent group "$g" >/dev/null 2>&1 && usermod -aG "$g" msx || true
done
mkdir -p /etc/sudoers.d
echo 'msx ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/msx
chmod 440 /etc/sudoers.d/msx

# Zona horaria, locale y teclado de consola
ln -sf /usr/share/zoneinfo/America/Caracas /etc/localtime
locale-gen || true
setupcon || true

# Servicios: kiosco en tty1 y consola de mantenimiento en tty2
systemctl disable getty@tty1.service 2>/dev/null || true
rm -f /etc/systemd/system/getty.target.wants/getty@tty1.service
systemctl enable msx-kiosk.service || true
systemctl enable getty@tty2.service || true
systemctl set-default multi-user.target || true
systemctl disable bluetooth.service 2>/dev/null || true
systemctl disable apt-daily.timer apt-daily-upgrade.timer 2>/dev/null || true
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target 2>/dev/null || true

# Alt+F4 desactivado: copia del rc.xml de openbox sin el atajo de cierre
mkdir -p /home/msx/.config/openbox
if [ -f /etc/xdg/openbox/rc.xml ]; then
    perl -0pe 's{<keybind key="A-F4">\s*<action name="Close"/>\s*</keybind>}{}s' \
        /etc/xdg/openbox/rc.xml > /home/msx/.config/openbox/rc.xml
    if grep -q 'A-F4' /home/msx/.config/openbox/rc.xml; then
        echo "AVISO: no se pudo quitar Alt+F4 de openbox" >&2
    fi
fi

# Cartuchos que no funcionan: no deben quedar restos de builds anteriores
rm -f /home/msx/.openMSX/share/systemroms/FMPAC.ROM \
      /home/msx/.openMSX/share/systemroms/MSXDOS2.ROM \
      /home/msx/msx-media/FMPAC.ROM /home/msx/msx-media/MSXDOS2.ROM

# El montaje de MSXMEDIA lo gestiona udev, no fstab
sed -i '/MSXMEDIA/d' /etc/fstab 2>/dev/null || true

# Propiedad y permisos del home (y .Xauthority ya creado)
touch /home/msx/.Xauthority
chown -R msx:msx /home/msx
chmod 755 /home/msx
chmod +x /home/msx/.local/bin/start-openmsx.sh /home/msx/.xinitrc

# Contrasena fija del kiosco (Debian 13 exige una contrasena robusta)
echo 'msx:msxcore' | chpasswd

# La imagen final usa los mirrors reales; el proxy local es solo para el build
cat > /etc/apt/sources.list <<'EOS'
deb http://deb.debian.org/debian trixie main contrib non-free-firmware non-free
deb http://deb.debian.org/debian trixie-updates main contrib non-free-firmware non-free
deb http://security.debian.org/debian-security trixie-security main contrib non-free-firmware non-free
EOS
rm -f /etc/apt/apt.conf.d/*proxy* /etc/apt/apt.conf.d/*Proxy* 2>/dev/null || true

# console-setup crea su mapa de teclado cacheado al instalarse, antes de que
# live-build copie /etc/default/keyboard (us/intl). Se borra el cache para que
# console-setup.service lo regenere al arrancar con la configuracion correcta.
rm -f /etc/console-setup/cached_*
EOF
chmod +x "$PROJ"/config/hooks/live/0100-msx.hook.chroot
rm -rf "$PROJ"/config/hooks/live/0100-msx.hook.chroot.bak 2>/dev/null || true

cat > "$PROJ"/README.md <<'EOF'
# MSXCore Live (openMSX 19.1)

Distribucion live minimalista basada en Debian 13 (trixie) que arranca
directamente openMSX en pantalla completa, pensada para PC de 2012 en
adelante, con arranque BIOS legacy y UEFI x64.

Incluye openMSX **19.1**, el paquete de Ubuntu 24.04 "noble" (compatible con
Debian 13), en lugar de openMSX 20. El resto de la configuracion, menus,
perfiles de maquina y automontaje es propio de MSXCore Live.

- Equipo (hostname): **MSXCORE**
- Usuario: **msx** / Contrasena: **msxcore**
- Perfiles de maquina: **MSX2_MSXCore** (por defecto) y **MSX1_MSXCore**

## Descarga

La ISO y la imagen para USB las compila GitHub Actions (ver
[Compilacion en GitHub Actions](#compilacion-en-github-actions)). Estos
enlaces apuntan siempre a la **ultima** compilacion:

| Fichero                   | Tamano          | Uso                               | Descarga |
|---------------------------|-----------------|-----------------------------------|----------|
| `msxcore-live.iso`        | 633.339.904 B   | ISO hibrida (CD o USB, BIOS/UEFI) | [descargar](https://github.com/msxcorelive/MSXCore/releases/latest/download/msxcore-live.iso) |
| `msxcore-live.img`        | 1.707.081.728 B | Imagen para USB (ISO + MSXMEDIA)  | [descargar](https://github.com/msxcorelive/MSXCore/releases/latest/download/msxcore-live.img) |
| `msxcore-live.img.sha256` | 83 B            | Suma SHA-256 del `.img`           | [descargar](https://github.com/msxcorelive/MSXCore/releases/latest/download/msxcore-live.img.sha256) |
| `build.log`               | ~200 KB         | Log de la compilacion             | [descargar](https://github.com/msxcorelive/MSXCore/releases/latest/download/build.log) |

Todas las versiones, con fecha y notas: [Releases](https://github.com/msxcorelive/MSXCore/releases).

Verificar la descarga:

    sha256sum -c msxcore-live.img.sha256            # Linux, macOS y WSL
    certutil -hashfile msxcore-live.img SHA256      # Windows (comparar a mano)

Para la ISO no se publica `.sha256`, basta con calcularla y compararla con el
resumen del job en la pestana Actions:

    sha256sum msxcore-live.iso

`msxcore-live.img` es una imagen dispersa: ocupa ~600 MiB reales en disco
aunque su tamano logico sea 1,6 GiB. `cache/` (~988 MiB) son los paquetes e
indices para recompilar: **no** se versiona ni se descarga, lo regenera el
primer build.

## Arranque
- Arranca en BIOS legacy y UEFI x64 (Secure Boot debe estar DESACTIVADO)
- Menu de texto tradicional, sin tema: autoarranque a los 5 segundos en la
  entrada "MSX - Live"; la segunda entrada es "MSX - Live (modo seguro)"
- systemd inicia `msx-kiosk.service` -> Xorg + openbox + openMSX fullscreen
- Si la sesion grafica se cierra, el servicio la reinicia sola

## Maquina MSX por defecto
- Arranca en **MSX2** con el perfil `MSX2_MSXCore` (Philips NMS 8250)
- **F8** o la **tecla Windows/Start** abren el menu rapido: General Menu / MSX2 (default) / MSX1 / Reset MSX / Close menu
- La barra de menu completa de openMSX 19.1 (Machine, Media, ...) aparece al
  mover el raton a la parte superior de la pantalla

Perfiles disponibles:
- `MSX2_MSXCore` (por defecto): perfil MSX2 (Philips NMS 8250)
- `MSX1_MSXCore`: perfil MSX1

## Teclas y consola
- **F8** o la **tecla Windows/Start**: menu rapido; **General Menu** (primera
  opcion) abre el menu principal de openMSX (Machine, Media, Settings, ...)
- Teclado en **English (US, intl., with dead keys)** en Xorg y en consola:
  tildes y enie mediante teclas muertas
- **F10**: consola de openMSX
- **Ctrl+Alt+F2**: consola del sistema (tty2), usuario `msx`, contrasena `msxcore`
- `sudo` sin contrasena
- **Alt+F4**: desactivado a proposito; no cierra openMSX (evita perder el kiosco)

El kiosco de tty1 lo lanza `msx-kiosk.service` (entra en conflicto con
`getty@tty1`). Las consolas tty1-tty6 **no tienen autologin**: el parametro
`noautologin` del cmdline desactiva el autologin que live-config crearia por
defecto, de modo que tty2 pide usuario y contrasena con normalidad.

## Sonido
Al arrancar, el mezclador del sistema (ALSA) se pone al **100 %** y sin
silencio: en algunos portatiles el nivel inicial deja el sonido casi inaudible
y el kiosco no tiene control de volumen. openMSX mantiene su propio volumen en
el valor por defecto (**75 %**); se puede cambiar desde la consola de openMSX
(F10) con `set volume <0-100>`.

## Particion de medios (MSXMEDIA)
La imagen para USB (`msxcore-live.img`) incluye una particion FAT32 con etiqueta
`MSXMEDIA` que se monta al arrancar en `/home/msx/msx-media`. Al inicio se
borran las carpetas **vacias** que hayan dejado memorias USB de ejecuciones
anteriores; se conservan `ROM`, `CAS`, `DSK`, `UTILES`, las carpetas con
contenido y las de memorias conectadas en ese momento. Desde Windows,
macOS o Linux aparece como una unidad normal con estas carpetas:

    ROM/    CAS/    DSK/    UTILES/

Copia ahi las ROMs de cartucho, las cintas (CAS) y los discos (DSK) y estaran
disponibles en openMSX desde el menu **Media**. Al ser FAT32 se puede escribir
desde cualquier sistema operativo. En Windows aparece como una unidad mas; si
no se le asigna letra automaticamente, asignala desde Administracion de discos.

## Dispositivos USB externos
Cualquier otra memoria USB (vfat/exfat/ntfs/ext2-4), con o sin tabla de
particiones, que se conecte antes o despues del arranque se monta sola como
una carpeta dentro de `/home/msx/msx-media`, usando el nombre de su etiqueta
(o `sdb1` si no tiene). Un pendrive etiquetado `JUEGOS` aparece en
`/home/msx/msx-media/JUEGOS`, junto a `ROM`, `CAS`, `DSK` y `UTILES`, y se
puede abrir desde el menu **Media** de openMSX. Si la etiqueta coincide con
una de esas carpetas se monta como `USB-<etiqueta>` para no taparlas, y si
hay varias memorias con la misma etiqueta se numeran (`JUEGOS-2`,
`JUEGOS-3`, ...). Al desconectar la memoria se desmonta y la carpeta vacia
desaparece.

Solo se consideran dispositivos USB. Se excluyen la particion `persistence`
(la gestiona live-boot), `MSXMEDIA` (se monta en la raiz de `msx-media`) y la
particion EFI (tipo 0xEF / GUID EFI).

## Grabar el USB
`msxcore-live.img` es la imagen para memoria USB y **no incluye el instalador de
Debian**: es solo el sistema live con la particion de medios. Sobrescribe todo
el contenido de la memoria.

- Linux: `sudo ./tools/flash-usb.sh /dev/sdX`
  (o `sudo dd if=msxcore-live.img of=/dev/sdX bs=4M status=progress conv=fsync`)
- Windows: Rufus en modo DD o Win32DiskImager, eligiendo `msxcore-live.img`
- Requiere una memoria de al menos 2 GB

`tools/make-usb-img.sh` genera la imagen a partir de la ISO; el tamano de la
particion de medios se ajusta con la variable `DATA_MB` (1 GB por defecto):

    sudo ./tools/make-usb-img.sh
    DATA_MB=2048 sudo ./tools/make-usb-img.sh

## Instalador de Debian (no incluido)
Esta version se configura con `--debian-installer none`: la ISO solo lleva el
sistema live y el menu ofrece unicamente "MSX - Live" y el modo seguro. No hay
entrada "Instalar" ni particionado guiado.

Para una variante con instalador:

1. En `setup-msx.sh`, cambiar `--debian-installer none` por
   `--debian-installer live`.
2. Ejecutar `sudo ./setup-msx.sh` y `sudo ./build-msx.sh`.

live-build anade entonces las entradas de instalacion a GRUB y a syslinux
(`menu.cfg` incluye `install.cfg`). Los ficheros del instalador ya estan
descargados en `cache/installer_debian-installer` (vmlinuz, initrd en modo
texto y variante GTK), asi que no hay que bajarlos otra vez salvo que Debian
publique un point release nuevo de trixie.

## Persistencia (opcional, en el USB)
1. Grabar `msxcore-live.img` con `dd` o Rufus en modo DD.
2. Crear otra particion con etiqueta `persistence` (ext4).
3. Dentro crear `persistence.conf` con:

       / union

4. Los cambios del sistema se guardaran ahi.

## Estructura del proyecto
    assets/machines/           perfiles de maquina de openMSX
    assets/scripts/            menu F8 de openMSX
    assets/udev/               reglas de automontaje USB
    assets/usb/                scripts de montaje de memorias USB
    assets/bootloaders/        plantilla del menu de syslinux (BIOS)
    vendor/openmsx19/          paquetes .deb de openMSX 19.1
    config/package-lists/      listas de paquetes del sistema
    config/hooks/live/         hooks de personalizacion del chroot
    config/includes.chroot/    archivos que se copian tal cual a la imagen
    config/bootloaders/        menus de arranque (syslinux y grub)
    setup-msx.sh               genera/regenera config/, README y hook
    build-msx.sh               compila la ISO (resultado en build.log)
    tools/                     verificacion, pruebas en QEMU y utilidades USB
    cache/                     cache de paquetes de live-build
    msxcore-live.img             imagen para USB (generada)
    msxcore-live.iso             ISO hibrida (generada)

`chroot/` y `binary/` son directorios intermedios de live-build. No se
conservan en el proyecto limpio: el siguiente `build-msx.sh` los recrea a
partir de `cache/`.

## Compilacion
Requisitos: WSL2 (Ubuntu/Debian) o Debian 13, root, ~8 GB libres y, la primera
vez, conexion a Internet. `setup-msx.sh` instala las dependencias (xorriso,
squashfs-tools, mtools, dosfstools, qemu-system-x86, ovmf, socat, imagemagick,
etc.) y el `live-build` de Debian 13 (el de Ubuntu no soporta UEFI).

    sudo ./setup-msx.sh              # dependencias + config/ + README
    sudo ./build-msx.sh              # compila la ISO (log en build.log)
    sudo ./tools/make-usb-img.sh     # genera msxcore-live.img + .sha256

Nota: `setup-msx.sh` regenera `README.md` a partir del bloque
`cat > "$PROJ"/README.md` que contiene; para cambiar la documentacion hay que
editar ese bloque.

## Cache y recompilacion
`cache/` conserva lo necesario para recompilar sin volver a descargar:

    cache/packages.bootstrap/          paquetes del debootstrap
    cache/packages.chroot/             paquetes del sistema live
    cache/packages.binary/             paquetes de la fase binary
    cache/bootstrap/ (o .tar)          arbol base de debootstrap
    cache/contents.chroot/             cache de listas de ficheros
    cache/installer_debian-installer/  instalador (variante futura)
    vendor/openmsx19/                  paquetes .deb de openMSX 19.1

El build descarga a traves de `apt-cacher-ng` (127.0.0.1:3142) y restaura
estas caches, de modo que un rebuild no vuelve a descargar los paquetes ya
cacheados. Desde cero (sin `chroot/` ni `binary/`) tarda unos 10-15 minutos.

`apt-cacher-ng` es opcional: si no esta escuchando, `build-msx.sh` aparta
`config/apt/apt.conf` y compila con los mirrors directos de Debian.

## Pruebas en QEMU
    ./tools/ver-iso.sh                  # valida la ISO sin arrancarla
    ./tools/test-iso.sh bios            # arranca la ISO en QEMU (BIOS)
    ./tools/test-iso.sh uefi            # arranca la ISO en QEMU (UEFI)
    ./tools/test-iso.sh stop            # detiene la instancia de prueba
    ./tools/test-usb.sh bios|uefi       # prueba msxcore-live.img como USB
    ./tools/test-usb-hotplug.sh plug    # monta un pendrive JUEGOS
    ./tools/test-usb-hotplug.sh unplug  # lo desconecta y verifica la limpieza

Las capturas y el OCR de las pruebas quedan en `.test/`.

## Empaquetado
Para archivar el proyecto completo (fuentes, cache y artefactos):

    cd /home/reytm2
    zip -r -y msx-linux.zip msx-linux

`-y` conserva los enlaces simbolicos de `cache/bootstrap`. El ZIP resultante
ronda los 2 GB.

## Compilacion en GitHub Actions
`.github/workflows/build-iso.yml` compila la ISO y la imagen USB en un runner
`ubuntu-24.04` (es una VM completa, con root, `mount` y `mtools`). No hace
falta apt-cacher-ng: `setup-msx.sh` detecta que el proxy no escucha y usa los
mirrors directos de Debian.

1. En GitHub: pestana **Actions** -> *Compilar ISO* -> **Run workflow**.
2. Entradas del workflow:
   - `data_mb`: tamano de la particion `MSXMEDIA` del `.img` (1024 por defecto)
   - `publicar`: crear un Release con los artefactos (marcado por defecto)
3. El job tarda unos 7 minutos: descarga ~600 MB de paquetes de Debian.
4. Resultados:
   - **Release** con tag `live-AAAAMMDD-HHMMSS`: `msxcore-live.iso`,
     `msxcore-live.img`, `msxcore-live.img.sha256` y `build.log`
   - **Artefacto** `msxcore-live-iso` con la ISO y el log, que caduca a los
     7 dias (el Release no caduca)
   - resumen del job con los `sha256sum` y el final de `build.log`

Los pasos son los mismos que en local:

    sudo ./setup-msx.sh
    sudo ./build-msx.sh
    sudo env DATA_MB=1024 ./tools/make-usb-img.sh
    ./tools/ver-iso.sh

En un repositorio publico los minutos de Actions son gratuitos, asi que cada
compilacion no tiene coste.

### Codespace en lugar de Actions
Un Codespace normal **no** puede ejecutar `lb build`: el contenedor no es
privilegiado y live-build necesita montar `/proc`, `/sys` y `/dev/pts`; solo
funcionaria con un contenedor Docker privilegiado. En cambio
`tools/make-usb-img.sh` si funciona sin privilegios (usa mtools con
desplazamiento, sin `loop` ni `mount`).

### Scripts y bits de ejecucion
Los `.sh`, los hooks y los scripts de `config/includes.chroot/` se guardan con
modo `100755`. Si se anaden desde Windows, git no ve el permiso (drvfs da 777
a todo) y el workflow falla con `Permission denied`, o live-build ignora el
hook. Hay que marcarlos a mano:

    git update-index --chmod=+x ruta/al/script.sh

## Nota legal
openMSX es software libre distribuido bajo licencia GPL. Los nombres y
marcas de las maquinas MSX pertenecen a sus respectivos titulares.
EOF

echo "[6/6] Configurando live-build..."
cd "$PROJ"
# Config nueva y limpia para el live-build de Debian
rm -rf "$PROJ"/config/binary "$PROJ"/config/bootstrap "$PROJ"/config/chroot \
       "$PROJ"/config/common "$PROJ"/config/source "$PROJ"/config/archives

# Etiquetas de GRUB: "MSX - Live" en lugar de "Live system"
GRUBSCRIPT=/usr/lib/live/build/binary_grub_cfg
if [ -f "$GRUBSCRIPT" ]; then
    sed -i 's/Grub_live_menu_entry "Live system (${_FLAVOUR})"/Grub_live_menu_entry "MSX - Live"/' "$GRUBSCRIPT"
    sed -i 's/Grub_live_menu_entry "Live system (${_FLAVOUR} fail-safe mode)"/Grub_live_menu_entry "MSX - Live (modo seguro)"/' "$GRUBSCRIPT"
fi

# (el instalador de Debian esta desactivado en esta imagen)

lb config \
  --mode debian \
  --distribution trixie \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --bootloaders "syslinux grub-efi" \
  --archive-areas "main contrib non-free-firmware non-free" \
  --mirror-bootstrap "$DEBIAN_MIRROR" \
  --parent-mirror-bootstrap "$DEBIAN_MIRROR" \
  --parent-mirror-chroot "http://deb.debian.org/debian" \
  --parent-mirror-chroot-security "http://security.debian.org/debian-security" \
  --mirror-chroot "http://deb.debian.org/debian" \
  --mirror-chroot-security "http://security.debian.org/debian-security" \
  --mirror-binary "http://deb.debian.org/debian" \
  --mirror-binary-security "http://security.debian.org/debian-security" \
  --bootappend-live "boot=live components quiet loglevel=3 noeject noautologin console=ttyS0,115200" \
  --debian-installer none \
  --memtest none \
  --uefi-secure-boot disable \
  --firmware-chroot false \
  --iso-application "MSXCore Live" \
  --iso-preparer "MSXCore Live build" \
  --iso-publisher "MSXCore Live" \
  --iso-volume "MSXCORE" \
  --linux-flavours amd64 \
  --apt-indices false \
  --apt-recommends false \
  --apt-source-archives false \
  --cache true \
  --cache-indices false \
  --cache-packages true \
  --initsystem systemd

echo "OK: proyecto preparado en $PROJ"
