#!/usr/bin/env bash
# Step 3a: remove files we no longer need.
# Run from the repo root.
#   ./strip.sh         dry run (only lists)
#   ./strip.sh --yes   delete
# Undo: git checkout -- .   (or git restore .)

if [ ! -f settings/version-number ] || [ ! -f scripts/playout_controls.sh ]; then
    echo "Run this from the repo root (RPi-Jukebox-RFID)."; exit 1
fi

DO=false
[ "$1" = "--yes" ] && DO=true

# ---- DROP LIST ---------------------------------------------------------
DROP=(
  # whole folders
  .github ci docs tests
  components/displays
  components/audio
  components/smart-home-automation
  components/synchronisation
  components/controls                      # usb encoder + old bt buttons
  components/bluetooth-sink-switch         # replaced by components/bluetooth
  components/rfid-reader/PN532
  components/gpio_control/test
  components/gpio_control/example_configs

  # root files
  composer.json composer.lock
  .markdownlint-cli2.yaml .flake8 .coveragerc .dockerignore
  CONTRIBUTING.md CODE_OF_CONDUCT.md
  packages-spotify.txt requirements-spotify.txt
  packages-autohotspot_dhcpcd.txt packages-autohotspot_NetworkManager.txt

  # scripts
  scripts/daemon_mqtt_client.py
  scripts/activate_amplifier.py
  scripts/Reader.py.Multi
  scripts/Reader.py.experimental.Multi
  scripts/Reader.py.kkmoonRFIDreader
  scripts/Reader.py.original
  scripts/Reader.py.pcsc
  scripts/RegisterDevice.py.Multi

  # sample configs we do not need
  misc/sampleconfigs/autohotspot
  misc/sampleconfigs/mopidy.conf.sample
  misc/sampleconfigs/locale.gen.sample
  misc/sampleconfigs/locale.sample
  misc/sampleconfigs/crontab-pi.jessie-default.sample
  misc/sampleconfigs/deviceName.txt.sample
  misc/sampleconfigs/phoniebox-bt-buttons.service.sample
  misc/sampleconfigs/phoniebox-activate-amplifier.service-default.sample
  misc/sampleconfigs/phoniebox-idle-watchdog-countdown.service.sample
  misc/sampleconfigs/wpa_supplicant.conf.sample
  misc/sampleconfigs/dhcpcd.conf-default-noHotspot.sample

  # web: unused pages and other languages (English only)
  htdocs/rss-mp3.php
  htdocs/index-lcd.php
  htdocs/test.php
  htdocs/inc.debug.php
  htdocs/ajax.loadMopidyStatus.php
  htdocs/lang/lang-de-DE.php
  htdocs/lang/lang-fr-FR.php
  htdocs/lang/lang-nl-NL.php

  # replaced by web/ and install.sh
  htdocs
  scripts/installscripts
)

# scripts/helperscripts: keep only inc.*.sh (used by WiFi page and install)
for f in scripts/helperscripts/*; do
  case "$(basename "$f")" in
    inc.*.sh) ;;
    *) DROP+=("$f") ;;
  esac
done

# misc: loose files (sample audio, presets, lastplayed)
for f in misc/*; do
  [ -f "$f" ] && DROP+=("$f")
done

# ---- RUN ---------------------------------------------------------------
n=0
for p in "${DROP[@]}"; do
  if [ -e "$p" ]; then
    n=$((n+1))
    if $DO; then rm -rf -- "$p"; echo "deleted  $p"; else echo "would delete  $p"; fi
  fi
done

echo
if $DO; then echo "Deleted $n items."; else echo "$n items found. Run './strip.sh --yes' to delete."; fi
