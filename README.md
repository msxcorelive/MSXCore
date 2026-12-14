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
