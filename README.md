# Phoniebox (slim)

RFID jukebox with a simple web app and Bluetooth speaker mode.
Based on [RPi-Jukebox-RFID](https://github.com/MiczFlor/RPi-Jukebox-RFID).

## Install

Needs: Raspberry Pi OS **Bullseye 32-bit**, user `pi`, WiFi.
Use a spare SD card and keep your old one as the backup.

```bash
sudo apt update && sudo apt full-upgrade -y && sudo reboot
# after the reboot:
sudo apt install -y git
git clone -b YOUR-BRANCH YOUR-REPO-URL /home/pi/RPi-Jukebox-RFID
cd /home/pi/RPi-Jukebox-RFID
sudo bash install.sh
sudo reboot
```

Open `http://<pi-name>.local`.

Then:

- `sudo smbpasswd -a pi` to use file sharing.
- Copy your music to `shared/audiofolders` and your card links to `shared/shortcuts`.
- Buttons use `settings/gpio_settings.ini`.
- Tailscale is not included.

## Replacing an original RPi-Jukebox-RFID install

Make an SD card image first. Copy `remove.sh` to `/home/pi`, then:

```bash
sudo bash remove.sh         # preview
sudo bash remove.sh --yes   # do it
```

It prints the next steps. Use those in place of the clone step above.

## Update

```bash
sudo git pull
sudo bash install.sh
```

## Undo

Put your old SD card back.
Bluetooth only: `./components/bluetooth/install-bluetooth.sh --uninstall`
