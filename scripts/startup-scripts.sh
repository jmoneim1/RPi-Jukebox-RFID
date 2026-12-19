#!/bin/bash
# Runs once at boot (service phoniebox-startup-scripts).

PATHDATA="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# global config: create if missing
if [ ! -f "$PATHDATA/../settings/global.conf" ]; then
    . "$PATHDATA/inc.writeGlobalConfig.sh"
fi
. "$PATHDATA/../settings/global.conf"

echo "Phoniebox is starting..."
cat "$PATHDATA/../settings/version-number"

# audio, playlists and shortcuts must be writable for the web app
sudo chmod -R 777 "${AUDIOFOLDERSPATH}"
sudo chmod -R 777 "${PLAYLISTSFOLDERPATH}"
sudo chmod -R 777 "$PATHDATA/../shared/shortcuts"

# wait until MPD runs
STATUS=0
while [ "$STATUS" != "ACTIVE" ]; do
    STATUS=$(echo -e status\\nclose | nc -w 1 localhost 6600 | grep 'OK MPD' | sed 's/^.*$/ACTIVE/')
    [ "$STATUS" != "ACTIVE" ] && sleep 1
done

# Volume: first the boot volume (the Pi sometimes starts at 0),
# then the startup volume (resets the volume if the kids turned it up).
"$PATHDATA/playout_controls.sh" -c=setvolumetobootvolume
"$PATHDATA/playout_controls.sh" -c=setvolumetostartup

# startup sound
mpgvolume=$((32768*${AUDIOVOLBOOT}/100))
echo "${mpgvolume} is the mpg123 startup volume"
/usr/bin/mpg123 -f -${mpgvolume} "$PATHDATA/../shared/startupsound.mp3"

# look for new music files
mpc update
