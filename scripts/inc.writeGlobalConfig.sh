#!/bin/bash
# Creates missing settings files with defaults, then writes settings/global.conf.
# Run it, or source it from another script.
# global.conf is loaded as shell code (also by root), so every value is checked.

_write_global_config() {
    local root set tmp
    root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
    set="$root/settings"
    tmp="$(mktemp "$set/.global.XXXXXX")" || return 1

    # _value KEY FILE DEFAULT PATTERN
    # creates FILE if missing; a value that does not match PATTERN becomes DEFAULT
    _value() {
        local v
        if [ ! -f "$set/$2" ]; then
            echo "$3" > "$set/$2"
            chmod 666 "$set/$2"     # plain data, changed by the web app and scripts
        fi
        IFS= read -r v < "$set/$2"
        [[ "$v" =~ ^($4)$ ]] || v="$3"
        echo "$1=\"$v\"" >> "$tmp"
    }

    local num='[0-9]{1,5}' word='[A-Z]+' path='/[^"$`\\]*'
    _value AUDIOFOLDERSPATH        Audio_Folders_Path          "$root/shared/audiofolders" "$path"
    _value PLAYLISTSFOLDERPATH     Playlists_Folders_Path      "$root/playlists"           "$path"
    _value SWIPEORPLACE            Swipe_or_Place              SWIPENOTPLACE "$word"
    _value SECONDSWIPE             Second_Swipe                RESTART       "$word"
    _value SECONDSWIPEPAUSE        Second_Swipe_Pause          2             "$num"
    _value SECONDSWIPEPAUSECONTROLS Second_Swipe_Pause_Controls ON           'ON|OFF'
    _value AUDIOVOLCHANGESTEP      Audio_Volume_Change_Step    3             "$num"
    _value AUDIOVOLMAXLIMIT        Max_Volume_Limit            100           "$num"
    _value AUDIOVOLMINLIMIT        Min_Volume_Limit            1             "$num"
    _value AUDIOVOLSTARTUP         Startup_Volume              0             "$num"
    _value AUDIOVOLBOOT            Volume_Boot                 30            "$num"
    _value VOLCHANGEIDLE           Change_Volume_Idle          TRUE          'TRUE|FALSE|OnlyUp|OnlyDown'
    _value IDLETIMESHUTDOWN        Idle_Time_Before_Shutdown   0             "$num"
    _value CHAPTEREXTENSIONS       CHAPTEREXTENSIONS           'mp4,m4a,m4b,m4r' '[A-Za-z0-9,]+'
    _value CHAPTERMINDURATION      CHAPTERMINDURATION          600           "$num"
    # fixed, not read from a file: root runs this command
    echo 'POWEROFFCMD="sudo poweroff"' >> "$tmp"
    unset -f _value

    mkdir -p "$root/playlists" "$root/shared/audiofolders"
    if [ ! -f "$set/debugLogging.conf" ]; then
        cp "$set/debugLogging.conf.sample" "$set/debugLogging.conf"
        chmod 644 "$set/debugLogging.conf"
    fi
    if [ ! -f "$set/rfid_trigger_play.conf" ]; then
        cp "$set/rfid_trigger_play.conf.sample" "$set/rfid_trigger_play.conf"
        chgrp www-data "$set/rfid_trigger_play.conf" 2>/dev/null
        chmod 664 "$set/rfid_trigger_play.conf"
    fi

    # control card numbers: the RFID service reads them from global.conf
    grep -E "^CMD[A-Z0-9]+=[\"']?[0-9]+[\"']?[[:space:]]*$" "$set/rfid_trigger_play.conf" \
        | tr -d "\"' \t\r" | sed -E 's/=(.*)/="\1"/' >> "$tmp"

    # replace in one step; only the owner can write
    chmod 644 "$tmp"
    mv -f "$tmp" "$set/global.conf"
}
_write_global_config
unset -f _write_global_config
