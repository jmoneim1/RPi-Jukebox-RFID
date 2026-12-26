#!/bin/bash
# Installs the Phoniebox on a fresh Raspberry Pi OS Bullseye (32-bit).
# Run: cd /home/pi/RPi-Jukebox-RFID && sudo bash install.sh
# Safe to run again if a step failed.
set -eo pipefail

HOME_DIR=/home/pi/RPi-Jukebox-RFID
AUDIO="$HOME_DIR/shared/audiofolders"
WM_DIR=/home/pi/WM8960-Audio-HAT
WM_COMMIT=dd2bc88788c5934fcda4efea624cd2ce09b9d0c7   # tested driver version
STEP="start"
trap 'echo; echo "FAILED at: $STEP"' ERR

die()  { echo "ERROR: $1"; exit 1; }
step() { STEP="$1"; echo; echo "== $1"; }
ask()  { local a; read -r -p "$1 [Y/n] " a; [[ ! "$a" =~ ^[Nn] ]]; }
as_pi() { sudo -u pi -H "$@"; }

# ---------- checks ----------
[ "$(id -u)" = 0 ] || die "Run with: sudo bash install.sh"
grep -q '^VERSION_CODENAME=bullseye' /etc/os-release || die "This needs Raspberry Pi OS Bullseye."
[ "$(cd "$(dirname "$0")" && pwd)" = "$HOME_DIR" ] || die "The repo must be in $HOME_DIR"
id pi >/dev/null 2>&1 || die "User 'pi' is missing."
as_pi sudo -n true 2>/dev/null || die "User 'pi' needs sudo without a password."

WM=n; BT=n
SOUND=n   # y = the WM8960 card is used
if [ -d /etc/wm8960-soundcard ] && dkms status 2>/dev/null | grep wm8960 | grep "$(uname -r)" | grep -q installed; then
    echo "WM8960 driver found, keeping it."
    SOUND=y
elif ask "Install the WM8960 sound card driver?"; then
    WM=y; SOUND=y
fi
if ask "Set up Bluetooth (phone to box)?"; then BT=y; fi

# ---------- packages ----------
step "Packages"
apt-get update -q
apt-get install -y -q acl alsa-utils at ffmpeg git lighttpd lsof mpc mpd mpg123 \
    netcat-traditional php-cgi php-cli python3-pip python3-rpi.gpio python3-spidev \
    samba samba-common-bin wireless-tools

if [ $WM = y ]; then
    step "WM8960 driver"
    [ -d "$WM_DIR" ] || as_pi git clone https://github.com/waveshare/WM8960-Audio-HAT "$WM_DIR"
    as_pi git -C "$WM_DIR" checkout -q "$WM_COMMIT"
    (cd "$WM_DIR" && ./install.sh)
    # its installer does not stop on errors, so check the result
    dkms status | grep wm8960 | grep "$(uname -r)" | grep -q installed \
        || die "Driver not built. Run 'sudo apt full-upgrade', reboot, then try again."
fi

step "Card reader"
raspi-config nonint do_spi 0
pip3 install -q --no-deps pi-rc522==2.3.0

# ---------- files and permissions ----------
step "Settings and permissions"
cd "$HOME_DIR"
mkdir -p "$AUDIO" shared/shortcuts playlists logs
for s in startupsound shutdownsound; do
    [ -f "shared/$s.mp3" ] || cp "misc/sampleconfigs/$s.mp3.sample" "shared/$s.mp3"
done
# code: only root can change it (the web app runs some of it as root)
chown -R root:root scripts components web
chmod -R u=rwX,go=rX scripts components web
chmod +x scripts/*.sh scripts/daemon_rfid_reader.py scripts/playlist_recursive_by_folder.php \
    components/gpio_control/gpio_control.py
# data: the services (pi) and the web app (www-data) both write here
chown -R pi:www-data settings shared playlists logs
setfacl -R -m u:pi:rwX,u:www-data:rwX settings shared playlists logs
setfacl -R -d -m u:pi:rwX,u:www-data:rwX settings shared playlists logs
chmod o+x /home/pi
rm -f settings/global.conf
as_pi bash scripts/inc.writeGlobalConfig.sh
[ -f settings/global.conf ] || die "global.conf was not created"

# ---------- music player and file sharing ----------
step "Music player (MPD)"
sed "s|%DIRaudioFolders%|$AUDIO|" misc/sampleconfigs/mpd.conf.sample > /etc/mpd.conf
if [ $SOUND = y ]; then
    sed -i 's|^\(\s*\)mixer_control.*|\1mixer_control   "Speaker"\n\1mixer_device    "hw:wm8960soundcard"|' /etc/mpd.conf
else
    sed -i 's|^\(\s*\)mixer_control.*|\1mixer_type      "software"|' /etc/mpd.conf
fi
chmod 644 /etc/mpd.conf
systemctl enable mpd

step "File sharing (Samba)"
sed "s|%DIRaudioFolders%|$AUDIO|" misc/sampleconfigs/smb.conf-default.sample > /etc/samba/smb.conf
systemctl enable smbd

# ---------- web app ----------
step "Web app"
install -m 440 -o root -g root misc/sampleconfigs/phoniebox-web.sudoers.sample /etc/sudoers.d/phoniebox-web.tmp
visudo -cf /etc/sudoers.d/phoniebox-web.tmp >/dev/null
mv /etc/sudoers.d/phoniebox-web.tmp /etc/sudoers.d/phoniebox-web
sed -i "s|^server.document-root.*|server.document-root        = \"$HOME_DIR/web\"|" /etc/lighttpd/lighttpd.conf
# "already enabled" gives exit code 2
lighty-enable-mod fastcgi fastcgi-php >/dev/null || [ $? = 2 ]
for d in /etc/php/*/cgi/conf.d; do
    printf 'upload_max_filesize = 500M\npost_max_size = 520M\nmax_file_uploads = 100\n' > "$d/99-phoniebox.ini"
done
systemctl enable lighttpd
systemctl restart lighttpd

# ---------- services ----------
step "Services"
for f in misc/sampleconfigs/phoniebox-{rfid-reader,startup-scripts}.service-default.sample \
         misc/sampleconfigs/phoniebox-{gpio-control,idle-watchdog}.service.sample; do
    name="$(basename "$f")"
    install -m 644 "$f" "/etc/systemd/system/${name%%.service*}.service"
done
systemctl daemon-reload
systemctl enable phoniebox-rfid-reader phoniebox-startup-scripts phoniebox-gpio-control phoniebox-idle-watchdog

if [ $BT = y ]; then
    step "Bluetooth (the build takes a long time)"
    as_pi bash "$HOME_DIR/components/bluetooth/install-bluetooth.sh"
fi

echo
echo "Done. Now run:  sudo reboot"
echo "Then open:      http://$(hostname).local"
echo "For file sharing, set a password once:  sudo smbpasswd -a pi"
