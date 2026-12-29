# MSXCore Live (openMSX 19.1)

**English** | [Español](README.es.md)

Minimal live distribution based on Debian 13 (trixie) that boots straight into
openMSX in fullscreen, aimed at PCs from 2012 onwards, with legacy BIOS and
UEFI x64 boot.

It ships openMSX **19.1**, the Ubuntu 24.04 "noble" package (compatible with
Debian 13), instead of openMSX 20: it still works with OpenGL 2 and older
graphics hardware, giving the widest possible compatibility with as many
64-bit PCs as possible, and it provides the complete openMSX 19.1 OSD menus
(machine, media, settings and console). The menus, machine profiles and USB
automount are specific to MSXCore Live.

- Host (hostname): **MSXCORE**
- User: **msx** / Password: **msxcore**
- Machine profiles (C-BIOS 0.38): **MSX1** (`C-BIOS_MSX1`, default), **MSX2** (`C-BIOS_MSX2`), **MSX2+** (`C-BIOS_MSX2+`) and **MSX turbo R** (`C-BIOS_MSXturboR`)

## Other MSXCore variants

MSXCore has three variants depending on the architecture and the type of computer:

- **MSXCore Modern** ([msxcorelive/MSXCore_Modern](https://github.com/msxcorelive/MSXCore_Modern)):
  live system with the LXDE desktop, **openMSX 22.0**, an integrated Calamares
  installer for internal disks, Samba sharing and a web manager. Aimed at modern
  64-bit PCs (OpenGL 2; openMSX 22 falls back to software GL when GLX is not
  functional). It keeps `MSXMEDIA`, `SYSBIOS`, the F8 menus and automount of local
  disks under `MSXMEDIA/LOCALDISK`.
- **MSXCore x86** ([msxcorelive/MSXCore_x86](https://github.com/msxcorelive/MSXCore_x86)):
  minimalist 32-bit kiosk based on Debian 12 with **openMSX 19.1**, aimed at very
  old hardware (from Socket 478 / Pentium 4) and compatible with computers without
  OpenGL 2 (Mesa llvmpipe). Includes a text-mode boot-menu installer for USB sticks
  or internal disks, and boots on legacy BIOS and 32-bit UEFI (IA32).

## Minimum hardware requirements (64-bit edition)
- **CPU**: 64-bit x86_64 processor (a PC from 2012 onwards is recommended).
- **RAM**: 1 GB minimum; 2 GB recommended.
- **Graphics**: any VGA-compatible adapter. OpenGL 2 is optional: when the GPU
  does not provide it, Mesa llvmpipe (software rendering) is used. The MSX
  4:3 image is centred on the desktop; 4:3 and widescreen monitors are
  supported.
- **Boot**: legacy BIOS or UEFI x64 (Secure Boot must be disabled).
- **Storage**: live system, no installation on disk; the USB image needs a
  stick of at least 2 GB.
- **Input / sound**: PS/2 or USB keyboard and mouse; optional ALSA-compatible
  sound card.

## Download

The ISO and the USB image are built by GitHub Actions (see
[Building on GitHub Actions](#building-on-github-actions)). These links always
point to the **latest** build:

| File                      | Size            | Purpose                             | Download |
|---------------------------|-----------------|-------------------------------------|----------|
| `msxcore-live-amd64.iso`        | 633,339,904 B   | Hybrid ISO (CD or USB, BIOS/UEFI)   | [download](https://github.com/msxcorelive/MSXCore/releases/latest/download/msxcore-live-amd64.iso) |
| `msxcore-live-amd64.img`        | 1,707,081,728 B | USB image (ISO + MSXMEDIA)          | [download](https://github.com/msxcorelive/MSXCore/releases/latest/download/msxcore-live-amd64.img) |
| `msxcore-live-amd64.img.sha256` | 83 B            | SHA-256 checksum of the `.img`      | [download](https://github.com/msxcorelive/MSXCore/releases/latest/download/msxcore-live-amd64.img.sha256) |
| `build.log`               | ~200 KB         | Build log                           | [download](https://github.com/msxcorelive/MSXCore/releases/latest/download/build.log) |

**Installers (recommended for USB sticks and internal drives):** instead of writing the
image by hand, use **WinStaller** or **LinuxStaller**. They write the ISO/EFI area and
rebuild the FAT32 `MSXMEDIA` partition (with optional ext2 `msxpersistence`). They are
published in the
[MSXCoreInstalers releases](https://github.com/msxcorelive/MSXCoreInstalers/releases)
and copied into the matching `live-*` releases of this repository by the daily sync
workflows:

| Installer | Embedded firmware | Platform | Download |
|---|---|---|---|
| `MSXCore-WinStaller-amd64.exe` | `msxcore-live-amd64.img` | Windows x64 | [releases](https://github.com/msxcorelive/MSXCoreInstalers/releases) |
| `MSXCore-LinuxStaller-amd64.AppImage` | `msxcore-live-amd64.img` | Linux x86_64 | [releases](https://github.com/msxcorelive/MSXCoreInstalers/releases) |

> **WARNING:** writing to a drive erases its partition table and all of its current
> content. Preparing an internal drive is equivalent to destroying its current
> content. Internal drives are disabled by default and require an explicit warning
> confirmation; the system/boot disk can never be selected or written.

All versions, with dates and notes: [Releases](https://github.com/msxcorelive/MSXCore/releases).

Verify the download:

    sha256sum -c msxcore-live-amd64.img.sha256            # Linux, macOS and WSL
    certutil -hashfile msxcore-live-amd64.img SHA256      # Windows (compare by hand)

No checksum file is published for the ISO; compute it and compare it with the
job summary on the Actions tab:

    sha256sum msxcore-live-amd64.iso

`msxcore-live-amd64.img` is a sparse image: it takes ~600 MiB of real disk space even
though its logical size is 1.6 GiB. `cache/` (~988 MiB) holds the packages and
indexes needed to rebuild: it is **not** versioned or downloaded, the first
build recreates it.

## Integrated installer in the boot menu (GRUB/syslinux)

The ISO (`msxcore-live-amd64.iso`) includes a text-mode installer built into the
boot menu to prepare a USB stick or an internal disk without depending on Windows
or Linux. It is not a Debian installer: it copies the MSXCore live image (ISO/EFI
area) to the target and creates the data and persistence partitions.

### How to start it
1. Boot the ISO (`msxcore-live-amd64.iso`) from CD/DVD or from a USB stick.
2. In the GRUB (UEFI) or syslinux (BIOS) menu choose the
   *Install MSXCore to USB or internal disk (erases target)* entry or press `i`.
3. The wizard runs in text mode on tty1 and first asks for the language:
   `1` English (default) or `2` Espanol. All prompts and confirmations use the
   selected language.

### What it does
- Detects the whole disk of the boot medium and copies the full ISO area with `dd`
  to another USB stick or to an internal disk.
- Creates the FAT32 `MSXMEDIA` partition (data) and, when chosen, the ext2
  `msxpersistence` partition (persistence).
- The medium it booted from can never be selected as target.

### Target and partitions
- **Extra USB stick:** persistence is optional. `MSXMEDIA` uses 60% of the space
  by default (or the size entered) and room is kept for persistence when enabled.
- **Internal disk:** shows an explicit warning that all of its content will be
  erased; you must type `ERASE ALL` (or `BORRAR TODO` in Spanish) and then
  `YES`/`SI`. The `msxpersistence` partition (ext2, 35% of usable space) is created
  by default. Both persistence and `MSXMEDIA` (FAT32, 60% by default) can be
  customised, and at least 1024 MiB are always reserved for `MSXMEDIA`.
- **Sizes:** `700M`, `1G`, `2.5G`, `10G`, etc. are accepted (`1G` = `1024M`).

> **WARNING — destructive:** writing to a drive erases its partition table and all
> of its current content. Preparing an internal drive is equivalent to destroying
> its current content; back up first and use it only when the whole disk is
> expendable.

## Boot
- Boots on legacy BIOS and UEFI x64 (Secure Boot must be DISABLED)
- Plain text menu, no theme: 5 second timeout to the "MSX - Live" entry; the
  second entry is "MSX - Live (safe mode)"
- systemd starts `msx-kiosk.service` -> Xorg + openbox + fullscreen openMSX
- If the graphical session exits, the service restarts it

## Default MSX machine
- Boots into the default machine saved in `MSXMEDIA/SYSBIOS/default-machine.txt`,
  or into **MSX1** (`C-BIOS_MSX1`) when there is no valid choice. If the
  default machine fails to start, `C-BIOS_MSX1` is tried
- **F8** or the **Windows/Start key** open the quick menu: General Menu /
  MSX1 / MSX2 / MSX2+ / MSX turbo R / Reset MSX / Close menu, plus
  `Default: ...` (default-machine selector). The active default is marked
  `[default]`. If there are extra machines in `MSXMEDIA/SYSBIOS/machines` or
  extensions in `MSXMEDIA/SYSBIOS/extensions`, `More machines (N)...` and
  `More extensions (N)...` are shown too and open submenus with their lists
  (MSXMEDIA ones tagged `[MSXMEDIA]`); the list is built when the submenu
  opens and `Back` (or the B key) returns to the F8 menu
- **Default: ...** opens the *Default machine* submenu with every machine
  listed in F8 (the built-in MSX1, MSX2, MSX2+ and MSX turbo R, plus the
  SYSBIOS machines) and the current one marked `[default]`. Selecting one
  saves `MSXMEDIA/SYSBIOS/default-machine.txt` (used from the next openMSX
  start) and updates the marks; choosing *MSX1* there restores `C-BIOS_MSX1`.
  On a volatile live system the menu shows `Default: <id> (session)` and
  *Default machine (not persistent)*
- The full openMSX 19.1 menu bar (Machine, Media, ...) shows up when the mouse
  reaches the top of the screen
- openMSX starts with `scanline 0` (scanlines disabled) for a clean pixel
  look; the rest of the openMSX video settings keep their defaults

Available profiles (C-BIOS 0.38, official 60 Hz international machines):
- `C-BIOS_MSX1` (default): MSX1, 64 kB RAM, TMS9929A, BASIC 1.0
- `C-BIOS_MSX2`: MSX2, 512 kB RAM, V9938, RTC, BASIC 2.0
- `C-BIOS_MSX2+`: MSX2+, 512 kB RAM, V9958, RTC, MSX-MUSIC, Kanji ROM,
  BASIC 3.0
- `C-BIOS_MSXturboR`: MSX turbo R, R800 and Z80, 512 kB RAM, V9958, RTC,
  PCM, MSX-MUSIC, MSX-MIDI, Kanji ROM, WD2793 with MSX-DOS 2 / Disk BASIC 2,
  BASIC 4.0

Optional C-BIOS 0.38 extensions installed under
`/home/msx/.openMSX/share/extensions/`:
- `C-BIOS_Disk` and `C-BIOS_Disk_2drives`: WD2793 disk controller with one or
  two drives for machines without a built-in disk drive
- `C-BIOS_MSX-DOS2`: MSX-DOS 2 cartridge for machines with a disk drive and at
  least 128 kB RAM
- `C-BIOS_MSX-MUSIC`: MSX-MUSIC cartridge (FM-PAC compatible with 8 kB SRAM)

The turbo R already includes the disk drive, MSX-DOS 2 and MSX-MUSIC. All
profiles use free firmware and include no proprietary ROMs. The licenses are
in `/home/msx/.openMSX/share/licenses/`. Other machines can be loaded from the
`SYSBIOS` folder of the media partition (see below).

## Keys and console
- **F8** or the **Windows/Start key**: quick menu; **General Menu** (first
  entry) opens the main openMSX menu (Machine, Media, Settings, ...)
- Keyboard is **English (US, intl., with dead keys)** in Xorg and on the
  console: accents and enye through dead keys
- **F10**: openMSX console
- **Ctrl+Alt+F2**: system console (tty2), user `msx`, password `msxcore`
- `sudo` without password
- **Alt+F4**: disabled on purpose; it does not close openMSX (avoids losing
  the kiosk)

The tty1 kiosk is started by `msx-kiosk.service` (it conflicts with
`getty@tty1`). Consoles tty1-tty6 have **no autologin**: the `noautologin`
cmdline parameter disables the autologin live-config would create by default,
so tty2 asks for user and password as usual.

## System packages (apt)
The image ships **apt** with the Debian mirrors configured and **Synaptic**
(`synaptic`) as graphical package manager, plus **NetworkManager**
(`network-manager`, `network-manager-gnome`, `wpasupplicant`, `rfkill`) to get
the machine online. NetworkManager is enabled at boot and manages wired, Wi-Fi
and other network adapters; only loopback is left to ifupdown.

- **Console (recommended for apt):** `Ctrl+Alt+F2`, user `msx`, password
  `msxcore`. Wired Ethernet connects automatically via DHCP. For Wi-Fi use
  `sudo nmtui` (or `nmcli`), then update and install packages:

      sudo apt update
      sudo apt install <package>
      sudo apt upgrade

  The first `apt update` is needed because the image ships without APT indices
  (`--apt-indices false`).
- **Graphical tools:** press **F11** to leave openMSX fullscreen and right-click
  the desktop; the Openbox menu includes *Synaptic Package Manager* and *Network
  Connections*. Their launchers run with the `msx` user's passwordless `sudo`.
- **Persistence:** installed packages and APT changes are kept only when the
  `msxpersistence` partition is present (see
  [Persistence](#persistence-optional-on-the-usb-stick)); otherwise they last
  only for the current session. To use persistence efficiently, prefer a USB 3
  or higher device; without persistence any USB device works.

## Sound
On boot the system mixer (ALSA) is set to **100 %** and unmuted: on some
laptops the initial level leaves the sound almost inaudible and the kiosk has
no volume control. openMSX keeps its own volume at the default value
(**75 %**); it can be changed from the openMSX console (F10) with
`set volume <0-100>`.

## Media partition (MSXMEDIA)
The USB image (`msxcore-live-amd64.img`) includes a FAT32 partition labelled
`MSXMEDIA` that is mounted at boot on `/home/msx/msx-media`. On startup the
**empty** folders left behind by USB sticks from previous runs are removed;
`ROM`, `CAS`, `DSK`, `UTILES`, `SYSBIOS`, folders with content and the sticks
connected at that moment are kept. From Windows, macOS or Linux it shows up
as a normal drive with these folders:

    ROM/    CAS/    DSK/    UTILES/    SYSBIOS/    LOCALDISK/

Copy cartridge ROMs, tapes (CAS) and disks (DSK) there and they will be
available in openMSX from the **Media** menu. Being FAT32 it can be written
from any operating system. On Windows it appears as one more drive; if no
letter is assigned automatically, assign one from Disk Management.

### Web manager (MSXMEDIA)
`msxweb.service` runs `/usr/local/bin/msxweb.py` (Flask + Waitress) on port 80
as user `msx`; `avahi-daemon` publishes the machine as `msxcore.local`. Open
one of these from any device on the same network:

- `http://msxcore.local/` (mDNS/Avahi)
- `http://<IP-of-the-MSXCore-machine>/`

Use HTTP basic auth with user `msx` and password `msxcore`. The web manager
lists, uploads, downloads, renames, deletes and creates folders, and edits
small text files inside `/home/msx/msx-media`. It refuses paths outside that
folder and rejects symlink escapes. It is protected only by basic auth over
plain HTTP, so keep it on a trusted LAN; the credentials can be changed with a
systemd drop-in for `MSXWEB_PASSWORD` on `msxweb.service` (kept with
`msxpersistence`). Changes to files in MSXMEDIA are written to the USB
partition, so they are available in openMSX and persist on the stick.

### Alternative MSX machines and extensions (SYSBIOS)
`SYSBIOS/` holds openMSX user data and its ROMs, so it can be added from
MSXMEDIA (USB on the live system or the local folder on an installed system):

    SYSBIOS/machines/       machine XML files (*.xml) and optional subfolders
    SYSBIOS/extensions/     extension XML files (*.xml) and optional subfolders
    SYSBIOS/systemroms/     ROM files used by machines and extensions
    SYSBIOS/README.TXT      instructions (English and Spanish)

Copy the machine XML into `SYSBIOS/machines/` and its ROMs into
`SYSBIOS/systemroms/` (subfolders are allowed; openMSX finds ROMs by their
SHA-1). If the XML uses relative paths, also copy its subfolder inside
`SYSBIOS/machines/`. To add an extension, copy its XML into
`SYSBIOS/extensions/` and any ROM it needs into `SYSBIOS/systemroms/`.
Then restart openMSX or the computer: machines appear under the
**F8 -> More machines...** submenu, extensions under **F8 -> More
extensions...**, and both also in the openMSX top menu bar and console.
At startup `/usr/local/bin/msx-sysbios` links `SYSBIOS/machines/*.xml`,
`SYSBIOS/extensions/*.xml` (and subfolders) into `~/.openMSX/share/machines/`
and `~/.openMSX/share/extensions/`, and `SYSBIOS/systemroms/` into
`~/.openMSX/share/systemroms/SYSBIOS`. On an installed system
`USB-MSXMEDIA/SYSBIOS` is also read as a lower-priority fallback.
`SYSBIOS/default-machine.txt` stores the optional default machine: one line
with its exact ID, for example `RainBIOS_MSX1` (optional `.xml` suffix, blank
lines and `#` comments ignored; maximum 64 characters, ASCII letters, digits,
`+`, `_`, `.` and `-`, never a path or code). The local file is read first and
`USB-MSXMEDIA/SYSBIOS/default-machine.txt` is the installed-system fallback.
A missing, invalid or unavailable choice is logged in `~/openmsx.log` and
`C-BIOS_MSX1` is used. The F8 *Default: ...* submenu creates or replaces the
local file. It is persistent on installed systems and on live with live-boot
persistence or the writable `MSXMEDIA` USB partition; otherwise the menu marks
it `(session)`.

Included example: **RainBIOS MSX1** (free firmware, BSD-3-Clause,
https://github.com/salvogendut/rainbios) in `SYSBIOS/machines/RainBIOS_MSX1.xml`
and `SYSBIOS/systemroms/rainbios_msx1.rom`; it shows up in
**F8 -> More machines...** as `RainBIOS MSX1` `[MSXMEDIA]` and can be used as
a template for adding other machines (license in
`SYSBIOS/RainBIOS-LICENSES.txt`). The same example and instructions are
included in every MSXCore variant.

## External USB devices
Any other USB stick (vfat/exfat/ntfs/ext2-4), with or without a partition
table, connected before or after boot is mounted automatically as a folder
inside `/home/msx/msx-media`, using its label as name (or `sdb1` if it has
none). A stick labelled `JUEGOS` shows up as `/home/msx/msx-media/JUEGOS`,
next to `ROM`, `CAS`, `DSK`, `UTILES` and `SYSBIOS`, and can be opened from
the openMSX **Media** menu. If the label matches one of those folders it is
mounted as `USB-<label>` so it does not shadow them, and several sticks with
the same label are numbered (`JUEGOS-2`, `JUEGOS-3`, ...). Unplugging the
stick unmounts it and the empty folder disappears.

Only USB devices are considered. The `msxpersistence` partition (and the
legacy `persistence` one; both handled by live-boot), `MSXMEDIA` (mounted at
the root of `msx-media`) and the EFI partition (type 0xEF / EFI GUID) are excluded.

## Writing the USB stick or an internal drive
`msxcore-live-amd64.img` is the USB stick image and **does not include the Debian
installer**: it is only the live system with the media partition.

**Preferred method: MSXCore WinStaller (Windows) or MSXCore LinuxStaller (Linux).**
Both tools prepare bootable USB sticks and internal drives from the official image:
they write the ISO/EFI area and rebuild a fresh FAT32 `MSXMEDIA` partition (1,024 MiB
by default, 128-32,768 MiB custom) with the full SYSBIOS tree. They are published in
the [MSXCoreInstalers releases](https://github.com/msxcorelive/MSXCoreInstalers/releases):

- Windows: `MSXCore-WinStaller-amd64.exe` (self-contained, requires administrator
  rights; select the target disk in the GUI).
- Linux: `MSXCore-LinuxStaller-amd64.AppImage` (portable, self-contained; physical
  writes elevate through `pkexec` or show the exact `sudo` command).
- Optional persistence: enable the **persistent system** option in either tool to
  add the ext2 `msxpersistence` partition automatically (see below).

> **WARNING — destructive:** writing to a drive erases its partition table and all
> of its current content. **Preparing an internal drive is equivalent to destroying
> its current content** (partitions, operating system and data). Internal drives are
> disabled by default in both tools, require an explicit warning confirmation, and
> the system/boot disk can never be selected or written. Back up first and use an
> internal drive only when the whole disk is expendable (for example, a dedicated
> MSXCore machine).

The ISO itself also includes an integrated installer in the boot menu for USB
sticks and internal disks (text mode, bilingual and without external tools); see
[Integrated installer in the boot menu](#integrated-installer-in-the-boot-menu-grubsyslinux).

Manual alternative (overwrites the whole content of the stick):

- Linux: `sudo ./tools/flash-usb.sh /dev/sdX`
  (or `sudo dd if=msxcore-live-amd64.img of=/dev/sdX bs=4M status=progress conv=fsync`)
- Windows: Rufus in DD mode or Win32DiskImager, selecting `msxcore-live-amd64.img`
- Requires a stick of at least 2 GB

`tools/make-usb-img.sh` builds the image from the ISO; the size of the media
partition is set with the `DATA_MB` variable (1 GB by default):

    sudo ./tools/make-usb-img.sh
    DATA_MB=2048 sudo ./tools/make-usb-img.sh

## Persistence (optional, on the USB stick)
The quickest way is the **persistent system** option in WinStaller/LinuxStaller,
which creates and populates the `msxpersistence` partition automatically.

To add it manually after writing `msxcore-live-amd64.img`:
1. Write `msxcore-live-amd64.img` with `dd` or Rufus in DD mode (or use the installer
   without the persistence option).
2. Create another partition labelled `msxpersistence` (ext4).
3. Inside it create `persistence.conf` with:

       / union

4. System changes will be stored there.

The label must be exactly `msxpersistence`; an old partition labelled
`persistence` is no longer used (it can be renamed with
`sudo e2label /dev/sdX4 msxpersistence`). This same partition keeps the packages
installed with `apt`/Synaptic and the network configuration.

> **USB speed:** to use persistence efficiently, prefer a high-speed USB
> device (USB 3 or higher). Without persistence, any USB device can be used.

## Project layout
    assets/machines/           openMSX machine profiles (C-BIOS 0.38, 60 Hz)
    assets/extensions/         openMSX extension profiles (C-BIOS 0.38)
    assets/systemroms/         free firmware ROMs (C-BIOS 0.38)
    assets/licenses/           licenses of the free firmware
    assets/msxmedia/           MSXMEDIA top-level README.TXT and LEEME.TXT
    assets/sysbios/            SYSBIOS README (bilingual) and RainBIOS example
    assets/scripts/            openMSX F8 menu and msx-sysbios.sh
    assets/udev/               USB automount rules
    assets/usb/                USB stick mount scripts
    assets/web/                web manager (msxweb.py) and its icon
    assets/bootloaders/        syslinux (BIOS) menu template
    assets/installer/          text-mode installer (GRUB/syslinux entry)
    vendor/openmsx19/          openMSX 19.1 .deb packages
    config/package-lists/      system package lists
    config/hooks/live/         chroot customisation hooks
    config/includes.chroot/    files copied verbatim into the image
    config/bootloaders/        boot menus (syslinux and grub)
    .github/workflows/         GitHub Actions build (build-iso.yml, sync-winstaller.yml, sync-linuxstaller.yml)
    setup-msx.sh               generates/regenerates config/ and the hooks
    build-msx.sh               builds the ISO (result in build.log)
    tools/                     verification, QEMU tests and USB utilities
    cache/                     live-build package cache
    msxcore-live-amd64.img           USB image (generated)
    msxcore-live-amd64.iso           hybrid ISO (generated)

`chroot/` and `binary/` are intermediate live-build directories. They are not
kept in the clean project: the next `build-msx.sh` recreates them from
`cache/`.

`README.md` (English) is the main documentation; `README.es.md` is the Spanish
version. Both are plain repository files, nothing regenerates them.

## Build
Requirements: WSL2 (Ubuntu/Debian) or Debian 13, root, ~8 GB free and, the
first time, Internet access. `setup-msx.sh` installs the dependencies
(xorriso, squashfs-tools, mtools, dosfstools, qemu-system-x86, ovmf, socat,
imagemagick, etc.) and the Debian 13 `live-build` (the Ubuntu one does not
support UEFI).

    sudo ./setup-msx.sh              # dependencies + config/
    sudo ./build-msx.sh              # builds the ISO (log in build.log)
    sudo ./tools/make-usb-img.sh     # writes msxcore-live-amd64.img + .sha256

To publish those files as a GitHub release (needs the `gh` CLI authenticated):

    ./tools/publish-release.sh

## Cache and rebuilds
`cache/` keeps what is needed to rebuild without downloading again:

    cache/packages.bootstrap/          debootstrap packages
    cache/packages.chroot/             live system packages
    cache/packages.binary/             binary phase packages
    cache/bootstrap/ (or .tar)         debootstrap base tree
    cache/contents.chroot/             file list cache
    vendor/openmsx19/                  openMSX 19.1 .deb packages

The build downloads through `apt-cacher-ng` (127.0.0.1:3142) and restores these
caches, so a rebuild does not download already cached packages again. From
scratch (no `chroot/`, no `binary/`) it takes about 10-15 minutes.

`apt-cacher-ng` is optional: if it is not listening, `build-msx.sh` moves
`config/apt/apt.conf` aside and builds with the Debian mirrors directly;
`setup-msx.sh` detects the same and configures `lb config` the same way.

## QEMU tests
    ./tools/ver-iso.sh                  # validates the ISO without booting it
    ./tools/test-iso.sh bios            # boots the ISO in QEMU (BIOS)
    ./tools/test-iso.sh uefi            # boots the ISO in QEMU (UEFI)
    ./tools/test-iso.sh stop            # stops the test instance
    ./tools/test-usb.sh bios|uefi       # tests msxcore-live-amd64.img as a USB stick
    ./tools/test-usb-hotplug.sh plug    # mounts a JUEGOS stick
    ./tools/test-usb-hotplug.sh unplug  # unplugs it and checks the cleanup
    sudo -E ./tools/ci-ntfs-test.sh     # headless: NTFS mount/read/write + unplug

Screenshots and test OCR output are left in `.test/`.

`tools/ci-ntfs-test.sh` is the headless NTFS test used by the **Build ISO**
workflow: it boots `msxcore-live-amd64.img` in QEMU, logs in on tty2 with the virtual
keyboard, hotplugs an NTFS stick labelled `JUEGOS`, checks the mount, reads
`TEST.TXT`, writes `ESCRITO.TXT`, syncs, unplugs and verifies the written file
and the cleanup of `MSXMEDIA`. It needs root and `tesseract-ocr`/`ntfs-3g`
(`mkfs.ntfs`, `ntfscp`, `ntfscat`, `ntfsls`).

## Building on GitHub Actions
`.github/workflows/build-iso.yml` builds the ISO and the USB image on an
`ubuntu-24.04` runner (a full VM: root, `mount` and `mtools` available).
apt-cacher-ng is not needed: `setup-msx.sh` notices the proxy is not listening
and uses the Debian mirrors directly.

1. On GitHub: **Actions** tab -> *Build ISO* -> **Run workflow**.
2. Workflow inputs:
   - `data_mb`: size of the `MSXMEDIA` partition in the `.img` (1024 by default)
   - `publish`: create a Release with the artefacts (ticked by default)
   - `ntfs_test`: boot the USB image in QEMU and verify NTFS hotplug mount,
     read, write and unplug cleanup (ticked by default)
3. The job takes about 7 minutes: it downloads ~600 MB of Debian packages.
4. Results:
   - **Release** tagged `live-AAAAMMDD-HHMMSS` with `msxcore-live-amd64.iso`,
     `msxcore-live-amd64.img`, `msxcore-live-amd64.img.sha256` and `build.log`
   - **Artifact** `msxcore-live-amd64-iso` with the ISO and the log, expiring after
     7 days (the Release does not expire)
   - **Artifact** `ntfs-test` with the NTFS test serial log and OCR captures
   - job summary with the `sha256sum` values and the end of `build.log`

Every step is a script, so the same commands work locally and the workflow
only orchestrates them:

    sudo ./setup-msx.sh
    sudo ./build-msx.sh
    sudo env DATA_MB=1024 ./tools/make-usb-img.sh
    ./tools/ver-iso.sh
    ./tools/publish-release.sh

On a public repository Actions minutes are free, so each build has no cost.

### Daily installer sync
`.github/workflows/sync-winstaller.yml` runs every day at 05:00 UTC and
`.github/workflows/sync-linuxstaller.yml` runs every day at 05:15 UTC (both can
be started manually from the Actions tab). They check the published Releases of
[msxcorelive/MSXCoreInstalers](https://github.com/msxcorelive/MSXCoreInstalers)
and, for every WinStaller or LinuxStaller release built from an `MSXCore` image,
resolve the source image tag from the release metadata and copy the matching assets
into that tag's `live-*` Release in this repository, **only if the asset is not
already present**:

- WinStaller: `MSXCore-WinStaller-amd64.exe` and its `.sha256`.
- LinuxStaller: `MSXCore-LinuxStaller-amd64.AppImage` and its `.AppImage.sha256`.

`BUILD-INFO-*.txt` files are not published or synchronized.

Both workflows read public releases of MSXCoreInstalers and write to this
repository with their own `GITHUB_TOKEN`; no PAT is needed.

### Who can run the build?
The workflow is `workflow_dispatch` only, and GitHub requires **write access**
to the repository to start it. Visitors of the public repository can see the
run history and download the releases, but the *Run workflow* button is
disabled for them and the API answers 403/404.

- Only the repository owner and collaborators with Write can run it.
- Anyone can fork the repository and run the same workflow in their own fork,
  using their own Actions minutes.
- Release assets are public and downloadable by anyone, no account needed.
- There is no `push` or `pull_request` trigger, so no code from forks is
  executed in this repository.

### Codespace instead of Actions
A plain Codespace **cannot** run `lb build`: the container is not privileged
and live-build needs to mount `/proc`, `/sys` and `/dev/pts`; only a
privileged Docker container would work. `tools/make-usb-img.sh` does work
unprivileged (it uses mtools with an offset, no `loop` and no `mount`).

### Scripts and executable bits
`.sh` files, hooks and the scripts under `config/includes.chroot/` are stored
with mode `100755`. When they are added from Windows, git does not see the
permission (drvfs gives 777 to everything) and the workflow fails with
`Permission denied`, or live-build ignores the hook. They have to be marked by
hand:

    git update-index --chmod=+x path/to/script.sh

## Legal notice
openMSX is free software distributed under the GPL license. The names and
trademarks of the MSX machines belong to their respective owners.

MSXCore Live includes no proprietary MSX BIOS/ROM files. The built-in
profiles use free firmware only:

- C-BIOS 0.38 (https://cbios.github.io/), official 60 Hz international
  machines `C-BIOS_MSX1`, `C-BIOS_MSX2`, `C-BIOS_MSX2+` and
  `C-BIOS_MSXturboR`, its four extensions (`C-BIOS_Disk`,
  `C-BIOS_Disk_2drives`, `C-BIOS_MSX-DOS2`, `C-BIOS_MSX-MUSIC`) and the
  associated ROMs, under the C-BIOS license (BSD 2-Clause).
- Kanji font data in `cbios_kanji.rom`: Shinonome 0.9.11 (public domain) plus
  own glyphs under BSD 2-Clause, see `C-BIOS-KANJI-LICENSE.txt`.

The complete license texts are copied with the image into
`/home/msx/.openMSX/share/licenses/` and stored in the repository under
`assets/licenses/`. ROMs and machine definitions that you add yourself into
the `SYSBIOS/` folder of `MSXMEDIA` are your responsibility.
