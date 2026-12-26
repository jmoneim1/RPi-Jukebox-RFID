#!/bin/bash
# Removes an original RPi-Jukebox-RFID (version 2) install, ready for install.sh.
#   sudo bash remove.sh         preview, changes nothing
#   sudo bash remove.sh --yes   do it
# Keeps WiFi, SSH, Tailscale, the sound driver and Bluetooth.
# Nothing of yours is deleted: the old folder is moved into a backup folder.
set -eo pipefail

OLD=/home/pi/RPi-Jukebox-RFID
B="/home/pi/phoniebox-backup-$(date +%Y%m%d-%H%M%S)"
SERVICES="phoniebox-rfid-reader phoniebox-startup-scripts phoniebox-gpio-control
phoniebox-idle-watchdog phoniebox-gpio-buttons phoniebox-rotary-encoder
phoniebox-buttons-usb-encoder phoniebox-startup-sound rfid-reader idle-watchdog gpio-buttons"
WEB_RULE='^[[:space:]]*www-data[[:space:]].*NOPASSWD:[[:space:]]*ALL[[:space:]]*$'

[ "$(id -u)" = 0 ] || { echo "Run with: sudo bash remove.sh"; exit 1; }
[ -d "$OLD" ] || { echo "No install found in $OLD"; exit 1; }
trap 'echo; echo "FAILED. Backup so far: $B"' ERR
cd /

found=""
for s in $SERVICES; do
    [ -f "/etc/systemd/system/$s.service" ] && found="$found $s"
done
packages="$(dpkg-query -W -f='${Package} ${db:Status-Status}\n' lighttpd 'php*-cgi' 2>/dev/null \
    | awk '$2 != "not-installed" {print $1}' | tr '\n' ' ')" || true
audio="$(cat "$OLD/settings/Audio_Folders_Path" 2>/dev/null || true)"

echo "Stop and remove services:${found:- none}"
echo "Remove the web server's full sudo rights"
echo "Purge packages: ${packages:-none}"
if [ -n "$packages" ]; then
    echo "  apt would remove:"
    apt-get -s purge $packages | awk '/^(Purg|Remv) / {print "    " $2}'
fi
echo "Move $OLD to $B/old-install"
case "$audio" in
    ""|"$OLD"/*) ;;
    *) echo "Note: your music is in $audio. It stays there." ;;
esac

if [ "$1" != "--yes" ]; then
    echo; echo "Preview only. To do it: sudo bash remove.sh --yes"
    exit 0
fi

echo; echo "== Backup to $B"
mkdir -p "$B/etc"
for f in /etc/mpd.conf /etc/samba/smb.conf /etc/lighttpd /etc/php /etc/asound.conf \
         /etc/sudoers /etc/sudoers.d /boot/config.txt /home/pi/PhonieboxInstall.conf; do
    [ -e "$f" ] && cp -a "$f" "$B/etc/"
done
for s in $found; do cp -a "/etc/systemd/system/$s.service" "$B/etc/"; done

echo "== Services"
for s in $found; do
    systemctl disable --now "$s.service" || true
    rm -f "/etc/systemd/system/$s.service"
done
systemctl daemon-reload
systemctl stop mpd.socket mpd.service || true

echo "== Sudo rights"
rm -f /etc/sudoers.d/www-data /etc/sudoers.d/phoniebox-web
if grep -qE "$WEB_RULE" /etc/sudoers; then     # older installs
    sed -E "/$WEB_RULE/d" /etc/sudoers > "$B/sudoers.new"
    visudo -cf "$B/sudoers.new" >/dev/null
    cat "$B/sudoers.new" > /etc/sudoers
    rm "$B/sudoers.new"
fi

echo "== Old files"
mv "$OLD" "$B/old-install"
rm -f /home/pi/PhonieboxInstall.conf

if [ -n "$packages" ]; then
    echo "== Web server"
    apt-get purge -y $packages
    rm -rf /etc/lighttpd
fi

cat <<END

Done. Next, install your version:

  git clone -b YOUR-BRANCH YOUR-REPO-URL $OLD
  rm -rf $OLD/shared
  sudo mv $B/old-install/shared $OLD/shared
  sudo cp $B/old-install/settings/gpio_settings.ini $OLD/settings/
  sudo cp $B/old-install/settings/rfid_trigger_play.conf $OLD/settings/
  cd $OLD && sudo bash install.sh

Once all works, free the space: sudo rm -rf $B
END
