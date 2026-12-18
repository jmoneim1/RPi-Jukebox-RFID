# Bluetooth (phone to box)

Phone plays through the box speaker over Bluetooth (A2DP sink, BlueALSA).
The last source to start wins (phone or MPD).

## Install

    cd ~/RPi-Jukebox-RFID/components/bluetooth
    ./install-bluetooth.sh

BlueALSA is built from source (commit `8bac18d`, `make -j1`). Needs about 10 min on a Pi Zero 2.

## Pair a phone

    sudo bt-pairing.sh start     # on for 3 minutes, box is "Phoniebox"
    sudo bt-pairing.sh status
    sudo bt-pairing.sh stop

The web app button calls the same script. Paired phones are trusted and reconnect alone.

## Undo

    ./install-bluetooth.sh --uninstall

## Files

| File | Job |
|---|---|
| `bluealsa.override.conf` | BlueALSA runs as speaker (`a2dp-sink`) |
| `bluealsa-aplay.service` | Plays phone audio into the shared ALSA `dmix` |
| `bt-pause-mpd.sh/.service` | Last source wins |
| `bt-pairing.sh` | Pairing mode |
