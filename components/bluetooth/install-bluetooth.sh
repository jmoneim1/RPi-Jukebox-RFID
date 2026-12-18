#!/usr/bin/env bash
# Phone-to-box Bluetooth (A2DP sink via BlueALSA).
# Usage: ./install-bluetooth.sh            install
#        ./install-bluetooth.sh --uninstall  undo
set -e
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${HOME}/bluez-alsa"
REF="8bac18d"   # tested BlueALSA commit
UNITS=/etc/systemd/system

if [ "$1" = "--uninstall" ]; then
    sudo systemctl disable --now bt-pause-mpd bluealsa-aplay bluealsa 2>/dev/null || true
    sudo rm -f $UNITS/bt-pause-mpd.service $UNITS/bluealsa-aplay.service \
               /usr/local/bin/bt-pause-mpd.sh /usr/local/bin/bt-pairing.sh
    sudo rm -rf $UNITS/bluealsa.service.d
    [ -d "$SRC/build" ] && (cd "$SRC/build" && sudo make uninstall) || true
    sudo systemctl daemon-reload
    echo "Bluetooth removed. Config.txt change is kept."
    exit 0
fi

echo "1/5 Packages"
sudo apt-get -qq -y update
sudo apt-get -qq -y install bluez bluez-tools mpc alsa-utils git autoconf automake \
    libtool pkg-config libasound2-dev libbluetooth-dev libdbus-1-dev \
    libglib2.0-dev libsbc-dev

echo "2/5 Bluetooth on"
CFG=/boot/config.txt
if grep -q '^dyoverlay=disable-bt' $CFG; then
    sudo cp $CFG $CFG.bak
    sudo sed -i '/^dyoverlay=disable-bt/d' $CFG   # typo line
fi
sudo systemctl enable --now hciuart bluetooth

echo "3/5 BlueALSA ($REF)"
if ! command -v bluealsad >/dev/null; then
    [ -d "$SRC" ] || git clone https://github.com/arkq/bluez-alsa.git "$SRC"
    cd "$SRC"
    git checkout "$REF"
    autoreconf --install
    mkdir -p build && cd build
    ../configure --enable-aplay --enable-systemd
    make -j1
    sudo make install
    sudo ldconfig
fi
BA="$(command -v bluealsad)"
APLAY="$(command -v bluealsa-aplay)"

echo "4/5 Files and services"
sudo mkdir -p $UNITS/bluealsa.service.d
sed "s|%BLUEALSAD%|$BA|" "$DIR/bluealsa.override.conf" | sudo tee $UNITS/bluealsa.service.d/override.conf >/dev/null
sed "s|%APLAY%|$APLAY|" "$DIR/bluealsa-aplay.service" | sudo tee $UNITS/bluealsa-aplay.service >/dev/null
sudo cp "$DIR/bt-pause-mpd.service" $UNITS/
sudo install -m 755 "$DIR/bt-pause-mpd.sh" /usr/local/bin/
sudo install -m 755 "$DIR/bt-pairing.sh" /usr/local/bin/
sudo systemctl daemon-reload

echo "5/5 Start"
sudo systemctl enable --now bluealsa bluealsa-aplay bt-pause-mpd
sudo bluetoothctl system-alias Phoniebox >/dev/null
echo "Done. Pair a phone with: sudo bt-pairing.sh start"
