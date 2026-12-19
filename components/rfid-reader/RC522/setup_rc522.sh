#!/usr/bin/env bash
# Sets up the RC522 RFID reader (SPI). Wiring: see README.md

JUKEBOX_HOME_DIR="/home/pi/RPi-Jukebox-RFID"

printf "Installing Python requirements for RC522...\n"
sudo python3 -m pip install --upgrade --force-reinstall --no-deps -q -r "${JUKEBOX_HOME_DIR}"/components/rfid-reader/RC522/requirements.txt

printf "Activating SPI...\n"
sudo raspi-config nonint do_spi 0

printf "Restarting phoniebox-rfid-reader service...\n"
sudo systemctl restart phoniebox-rfid-reader.service

printf "Done.\n"
