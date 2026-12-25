#!/bin/bash
# All player logic in one place. Called from the web app, GPIO buttons and cards.
# Usage:   ./playout_controls.sh -c=COMMAND [-v=VALUE] [-d=FOLDER]
# Example: ./playout_controls.sh -c=setvolume -v=40
# Commands: see the case list at the bottom.

NOW=`date +%Y-%m-%d.%H:%M:%S`
PATHDATA="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
LOG="${PATHDATA}/../logs/debug.log"

. "${PATHDATA}/../settings/debugLogging.conf"

dbg() {
    if [ "${DEBUG_playout_controls_sh}" == "TRUE" ]; then echo "$1" >> "$LOG"; fi
}
dbg "########### SCRIPT playout_controls.sh ($NOW) ##"

# global config (create if missing)
if [ ! -f "${PATHDATA}/../settings/global.conf" ]; then
    . "${PATHDATA}/inc.writeGlobalConfig.sh"
fi
. "${PATHDATA}/../settings/global.conf"

# file that stores the volume while muted (exists only while muted)
VOLFILE="${PATHDATA}/../settings/Audio_Volume_Level"

# read -c= -v= -d= from the command line
. "${PATHDATA}/inc.readArgsFromCommandLine.sh"
dbg "VAR COMMAND: ${COMMAND}"
dbg "VAR VALUE: ${VALUE}"

#############################################################
# Helpers

mpd_send() { echo -e "$1\nclose" | nc -w 1 localhost 6600; }
mpd_get()  { mpd_send status | grep -o -P "(?<=^$1: ).*"; }
get_volume() { mpd_get volume; }
set_volume() { mpd_send "setvol $1" > /dev/null; }

# keep a volume between min and max limit
clamp_volume() {
    local v="$1"
    [ "$v" -gt "$AUDIOVOLMAXLIMIT" ] && v="$AUDIOVOLMAXLIMIT"
    [ "$v" -lt "$AUDIOVOLMINLIMIT" ] && v="$AUDIOVOLMINLIMIT"
    echo "$v"
}

# restore the volume if muted
unmute() {
    if [ -f "$VOLFILE" ]; then
        set_volume "$(cat "$VOLFILE")"
        rm -f "$VOLFILE"
    fi
}

# save play position, clear playlist, switch shuffle off
save_and_clear() {
    "${PATHDATA}/resume_play.sh" -c=savepos && mpc clear
    if [ "$(mpd_get random)" == "1" ]; then mpc random off; fi
}

apt_busy() {
    local f
    for f in /var/lib/apt/lists/lock /var/lib/dpkg/lock /var/cache/apt/archives/lock; do
        sudo lsof "$f" > /dev/null 2>&1 && return 0
    done
    return 1
}
wait_for_apt() { while apt_busy; do sleep 5; done; }

# volume up (+1) or down (-1), $VALUE = number of steps
change_volume() {
    local dir="$1"
    # is a change allowed while not playing?
    if [ "$dir" == "1" ]; then blocked="^(FALSE|OnlyDown)$"; else blocked="^(FALSE|OnlyUp)$"; fi
    if [[ "$VOLCHANGEIDLE" =~ $blocked ]]; then
        [ "$(mpd_get state)" != "play" ] && exit 1
    fi
    if [ -f "$VOLFILE" ]; then unmute; return; fi
    [ -z "$VALUE" ] && VALUE=1
    local cur="$(get_volume)"
    cur="${cur:-0}"
    local new=$((cur + dir * AUDIOVOLCHANGESTEP * VALUE))
    new="$(clamp_volume "$new")"
    dbg "   volume $cur -> $new"
    set_volume "$new"
}

#############################################################
# Chapter info (only needed for the three chapter commands)

if [[ "$COMMAND" =~ ^(getchapters|playerprevchapter|playernextchapter)$ ]]; then

    sec_to_ms() {
        SECONDSPART="$(cut -d '.' -f 1 <<< "$1")"
        MILLISECONDSPART="$(cut -d '.' -f 2 <<< "$1")"
        MILLISECONDSPART_NORMALIZED="$(echo "$MILLISECONDSPART" | cut -c1-3 | sed 's/^0*//')"
        [ "" == "$SECONDSPART" ] && SECONDSPART="0"
        [ "" == "$MILLISECONDSPART_NORMALIZED" ] && MILLISECONDSPART_NORMALIZED="0"
        echo "$((${SECONDSPART} * 1000 + ${MILLISECONDSPART_NORMALIZED}))"
    }

    CURRENT_SONG_INFO=$(mpd_send currentsong)
    CURRENT_SONG_FILE=$(echo "$CURRENT_SONG_INFO" | grep -o -P '(?<=file: ).*')
    CURRENT_SONG_FILE_ABS="${AUDIOFOLDERSPATH}/${CURRENT_SONG_FILE}"
    CURRENT_SONG_DIR="$(dirname -- "$CURRENT_SONG_FILE_ABS")"
    CURRENT_SONG_BASENAME="$(basename -- "${CURRENT_SONG_FILE_ABS}")"
    CURRENT_SONG_FILE_EXT="${CURRENT_SONG_BASENAME##*.}"
    STATUS=$(mpd_send status)
    CURRENT_SONG_ELAPSED=$(echo "$STATUS" | grep -o -P '(?<=elapsed: ).*')
    CURRENT_SONG_DURATION=$(echo "$STATUS" | grep -o -P '(?<=duration: ).*')

    CHAPTERS_FILE="${CURRENT_SONG_DIR}/${CURRENT_SONG_BASENAME%.*}.chapters.json"
    dbg "chapters file: $CHAPTERS_FILE"

    if [ "$(grep -wo "$CURRENT_SONG_FILE_EXT" <<< "$CHAPTEREXTENSIONS")" == "$CURRENT_SONG_FILE_EXT" ]; then
        CHAPTER_SUPPORT_FOR_EXTENSION="1"
    else
        CHAPTER_SUPPORT_FOR_EXTENSION="0"
    fi

    if [ "$(printf "${CURRENT_SONG_DURATION}\n${CHAPTERMINDURATION}\n" | sort -g | head -n1)" == "${CHAPTERMINDURATION}" ]; then
        CHAPTER_SUPPORT_FOR_DURATION="1"
    else
        CHAPTER_SUPPORT_FOR_DURATION="0"
    fi
    dbg "chapters: extension=$CHAPTER_SUPPORT_FOR_EXTENSION duration=$CHAPTER_SUPPORT_FOR_DURATION"

    if [ "${CHAPTER_SUPPORT_FOR_EXTENSION}${CHAPTER_SUPPORT_FOR_DURATION}" == "11" ]; then
        if ! [ -f "${CHAPTERS_FILE}" ]; then
            dbg "chapters file does not exist - export triggered"
            ffprobe -i "${CURRENT_SONG_FILE_ABS}" -print_format json -show_chapters -loglevel error > "${CHAPTERS_FILE}" &
        fi

        CHAPTER_START_TIMES="$( ( echo -e $CURRENT_SONG_ELAPSED & grep 'start_time' "$CHAPTERS_FILE" | cut -d '"' -f 4 | sed 's/000$//') | sort -V)"
        ELAPSED_MATCH_CHAPTER_COUNT=$(grep "$CURRENT_SONG_ELAPSED" <<< "$CHAPTER_START_TIMES" | wc -l)

        # elapsed and chapter start exactly match -> skip one line
        if [ "$ELAPSED_MATCH_CHAPTER_COUNT" == "2" ]; then
            PREV_CHAPTER_START=$(grep "$CURRENT_SONG_ELAPSED" -B 1 <<< "$CHAPTER_START_TIMES" | head -n1)
            CURRENT_CHAPTER_START="$CURRENT_SONG_ELAPSED"
        else
            PREV_CHAPTER_START=$(grep "$CURRENT_SONG_ELAPSED" -B 2 <<< "$CHAPTER_START_TIMES" | head -n1)
            CURRENT_CHAPTER_START=$(grep "$CURRENT_SONG_ELAPSED" -B 1 <<< "$CHAPTER_START_TIMES" | head -n1)
        fi
        NEXT_CHAPTER_START=$(grep "$CURRENT_SONG_ELAPSED" -A 1 <<< "$CHAPTER_START_TIMES" | tail -n1)
    fi
fi

#############################################################
# Commands

case $COMMAND in
    shutdown)
        wait_for_apt
        save_and_clear
        sleep 1
        /usr/bin/mpg123 "${PATHDATA}/../shared/shutdownsound.mp3"
        sleep 3
        ${POWEROFFCMD}
        ;;
    shutdownsilent)
        wait_for_apt
        save_and_clear
        ${POWEROFFCMD}
        ;;
    reboot)
        save_and_clear
        sudo reboot
        ;;
    shutdownafter)
        # -v=0 removes the timer
        for i in `sudo atq -q t | awk '{print $1}'`; do sudo atrm $i; done
        if [ "${VALUE:-0}" -gt 0 ]; then
            echo "${PATHDATA}/playout_controls.sh -c=shutdownsilent" | at -q t now + ${VALUE} minute
        fi
        ;;
    shutdownvolumereduction)
        # lower the volume in 10 steps, then shut down after VALUE minutes
        for i in `sudo atq -q r | awk '{print $1}'`; do sudo atrm $i; done
        for i in `sudo atq -q q | awk '{print $1}'`; do sudo atrm $i; done
        if [ "${VALUE:-0}" -gt 0 ]; then
            VOLPERCENT="$(get_volume)"
            VOLSTEP=$((VOLPERCENT / 10))
            TIMESTEP=$((VALUE / 10))
            for i in $(seq 1 10); do
                VOLPERCENT=$((VOLPERCENT - VOLSTEP))
                echo "${PATHDATA}/playout_controls.sh -c=setvolume -v=${VOLPERCENT}" | at -q r now + $((i * TIMESTEP - 1)) minute
            done
            echo "${PATHDATA}/playout_controls.sh -c=shutdownsilent" | at -q q now + ${VALUE} minute
        fi
        ;;
    scan)
        # look for new or changed music files
        mpc update
        ;;
    mute)
        # toggle: mute stores the volume in $VOLFILE, unmute restores it
        if [ ! -f "$VOLFILE" ]; then
            get_volume > "$VOLFILE"
            set_volume 0
        else
            unmute
        fi
        ;;
    setvolume)
        set_volume "$(clamp_volume "$VALUE")"
        ;;
    volumeup)
        change_volume 1
        ;;
    volumedown)
        change_volume -1
        ;;
    getvolume)
        get_volume
        ;;
    getchapters)
        if [ -f "${CHAPTERS_FILE}" ]; then cat "${CHAPTERS_FILE}"; fi
        ;;
    setmaxvolume)
        # lower the current and startup volume if they are above the new limit
        if [ "$(get_volume)" -gt "${VALUE}" ]; then set_volume "${VALUE}"; fi
        if [ "${AUDIOVOLSTARTUP}" -gt "${VALUE}" ]; then
            echo "$VALUE" > "${PATHDATA}/../settings/Startup_Volume"
        fi
        echo "$VALUE" > "${PATHDATA}/../settings/Max_Volume_Limit"
        . "${PATHDATA}/inc.writeGlobalConfig.sh"
        ;;
    getmaxvolume)
        echo $AUDIOVOLMAXLIMIT
        ;;
    setvolstep)
        echo "$VALUE" > "${PATHDATA}/../settings/Audio_Volume_Change_Step"
        . "${PATHDATA}/inc.writeGlobalConfig.sh"
        ;;
    getvolstep)
        echo $AUDIOVOLCHANGESTEP
        ;;
    setstartupvolume)
        [ "${VALUE}" -gt "$AUDIOVOLMAXLIMIT" ] && VALUE=$AUDIOVOLMAXLIMIT
        echo "$VALUE" > "${PATHDATA}/../settings/Startup_Volume"
        . "${PATHDATA}/inc.writeGlobalConfig.sh"
        ;;
    getstartupvolume)
        echo ${AUDIOVOLSTARTUP}
        ;;
    setvolumetostartup)
        # 0 = disabled
        if [ "${AUDIOVOLSTARTUP}" == 0 ]; then exit 1; fi
        set_volume "${AUDIOVOLSTARTUP}"
        ;;
    setbootvolume)
        [ "${VALUE}" -gt "$AUDIOVOLMAXLIMIT" ] && VALUE=$AUDIOVOLMAXLIMIT
        echo "$VALUE" > "${PATHDATA}/../settings/Volume_Boot"
        . "${PATHDATA}/inc.writeGlobalConfig.sh"
        ;;
    getbootvolume)
        echo ${AUDIOVOLBOOT}
        ;;
    setvolumetobootvolume)
        if [ "${AUDIOVOLBOOT}" == 0 ]; then exit 1; fi
        set_volume "${AUDIOVOLBOOT}"
        ;;
    playerstop)
        "${PATHDATA}/resume_play.sh" -c=savepos && mpc stop
        ;;
    playerstopafter)
        for i in `sudo atq -q s | awk '{print $1}'`; do sudo atrm $i; done
        if [ "${VALUE:-0}" -gt 0 ]; then
            echo "${PATHDATA}/resume_play.sh -c=savepos && mpc stop" | at -q s now + ${VALUE} minute
        fi
        ;;
    playernext)
        unmute
        mpc next
        ;;
    playerprev)
        unmute
        mpc prev
        ;;
    playerprevchapter)
        CURRENT_SONG_ELAPSED_MS=$(sec_to_ms "$CURRENT_SONG_ELAPSED")
        CURRENT_CHAPTER_START_MS=$(sec_to_ms "$CURRENT_CHAPTER_START")
        DIFF_MS=$((CURRENT_SONG_ELAPSED_MS - CURRENT_CHAPTER_START_MS))
        # more than 5 s into the chapter: go to its start, else to the previous one
        if [ "$DIFF_MS" -gt 5000 ]; then
            dbg "seek to current chapter: $CURRENT_CHAPTER_START"
            mpd_send "seekcur $CURRENT_CHAPTER_START" > /dev/null
        else
            dbg "seek to previous chapter: $PREV_CHAPTER_START"
            mpd_send "seekcur $PREV_CHAPTER_START" > /dev/null
        fi
        ;;
    playernextchapter)
        if ! [ "$NEXT_CHAPTER_START" == "$CURRENT_SONG_ELAPSED" ]; then
            dbg "next chapter $NEXT_CHAPTER_START"
            mpd_send "seekcur $NEXT_CHAPTER_START" > /dev/null
        else
            dbg "last chapter already playing"
        fi
        ;;
    playerrewind)
        # first track of the playlist
        unmute
        mpc play 1
        ;;
    playerpause)
        # toggle pause/play
        unmute
        mpc toggle
        ;;
    playerpauseforce)
        # pause, only if playing. -v=SECONDS waits first
        if [ -n "${VALUE}" ]; then /bin/sleep "$VALUE"; fi
        if [ "$(mpd_get state)" == "play" ]; then mpc pause; fi
        ;;
    playerplay)
        # play / resume. -v=N starts track N of the playlist
        . "${PATHDATA}/inc.settingsFolderSpecific.sh"
        unmute
        if [ "$(mpd_get state)" == "pause" ]; then
            mpd_send "play $VALUE" > /dev/null
        else
            mpc play $VALUE
        fi
        ;;
    playerremove)
        . "${PATHDATA}/inc.settingsFolderSpecific.sh"
        mpc del $VALUE
        ;;
    playermoveup)
        . "${PATHDATA}/inc.settingsFolderSpecific.sh"
        mpc move $(($VALUE)) $(($VALUE-1))
        ;;
    playermovedown)
        . "${PATHDATA}/inc.settingsFolderSpecific.sh"
        mpc move $(($VALUE)) $(($VALUE+1))
        ;;
    playerseek)
        # -v=+15 / -v=-10 relative, -v=120 absolute (seconds)
        unmute
        if [[ $VALUE =~ ^[0-9] ]]; then
            mpd_send "seekcur $VALUE" > /dev/null
        else
            CUR_POS=$(mpd_get elapsed | awk '{print int($1)}')
            NEW_POS=$((CUR_POS + VALUE))
            mpd_send "seekcur $NEW_POS" > /dev/null
        fi
        ;;
    playerreplay)
        unmute
        mpc seek 0
        ;;
    playerrepeat)
        # -v=single | playlist | off
        case ${VALUE} in
            single)   mpc repeat on;  mpc single on ;;
            playlist) mpc repeat on;  mpc single off ;;
            *)        mpc repeat off; mpc single off ;;
        esac
        ;;
    playershuffle)
        mpc shuffle
        ;;
    playlistclear)
        "${PATHDATA}/resume_play.sh" -c=savepos
        mpc clear
        ;;
    playlistaddplay)
        # clear, load playlist -v=NAME of folder -d=FOLDER, then play (with resume)
        dbg "   playlistaddplay VALUE: $VALUE FOLDER: $FOLDER"
        mpc clear
        mpc load "${VALUE//\//SLASH}"
        "${PATHDATA}/single_play.sh" -c=single_check -d="${FOLDER}"
        "${PATHDATA}/shuffle_play.sh" -c=shuffle_check -d="${FOLDER}"
        unmute
        "${PATHDATA}/resume_play.sh" -c=resume -d="${FOLDER}"
        # remember the folder
        echo "${FOLDER}" > "${PATHDATA}/../settings/Latest_Folder_Played"
        sudo chown pi:www-data "${PATHDATA}/../settings/Latest_Folder_Played"
        sudo chmod 777 "${PATHDATA}/../settings/Latest_Folder_Played"
        ;;
    playlistadd)
        # load playlist, no autoplay
        mpc load "${VALUE}"
        ;;
    playlistappend)
        mpc add file://"${VALUE}"
        unmute
        mpc play
        ;;
    playsinglefile)
        mpc clear
        mpc add file://"${VALUE}"
        mpc repeat off
        mpc single on
        unmute
        mpc play
        ;;
    setidletime)
        echo "$VALUE" > "${PATHDATA}/../settings/Idle_Time_Before_Shutdown"
        . "${PATHDATA}/inc.writeGlobalConfig.sh"
        sudo systemctl restart phoniebox-idle-watchdog.service &
        ;;
    getidletime)
        echo $IDLETIMESHUTDOWN
        ;;
    enablewifi)
        rfkill unblock wifi
        ;;
    disablewifi)
        rfkill block wifi
        ;;
    togglewifi)
        if rfkill list wifi | grep -qi "Soft blocked: no"; then
            echo "Wifi will now be deactivated"
            rfkill block wifi
        else
            echo "Wifi will now be activated"
            rfkill unblock wifi
        fi
        ;;
    randomcard)
        # play a random card from the shortcuts
        NUM_CARDS=$(find "$AUDIOFOLDERSPATH/../shortcuts/" -maxdepth 1 -name '[0-9]*' | wc -l)
        if (($NUM_CARDS>0)); then
            RANDOMCARDID=$(ls -d "$AUDIOFOLDERSPATH"/../shortcuts/[0-9]* | shuf -n 1 | xargs basename)
            dbg "playing random card $RANDOMCARDID"
            "${PATHDATA}/rfid_trigger_play.sh" --cardid=$RANDOMCARDID
        fi
        ;;
    randomfolder)
        NUM_FOLDERS=$(find "$AUDIOFOLDERSPATH" -mindepth 1 -maxdepth 1 -type d -printf '1' | wc -c)
        if (($NUM_FOLDERS>0)); then
            RANDOMFOLDER=$(ls -d "$AUDIOFOLDERSPATH"/*/ | shuf -n 1 | xargs -d '\n' basename)
            dbg "playing random folder \"$RANDOMFOLDER\""
            "${PATHDATA}/rfid_trigger_play.sh" --dir="$RANDOMFOLDER"
        fi
        ;;
    randomtrack)
        # jump to a random track of the playlist (no shuffle)
        NUM_TRACKS=$(mpd_get playlistlength)
        if (($NUM_TRACKS > 0)); then
            mpc play $(((RANDOM % NUM_TRACKS) + 1))
        fi
        ;;
    *)
        echo Unknown COMMAND $COMMAND VALUE $VALUE
        dbg "Unknown COMMAND ${COMMAND} VALUE ${VALUE}"
        ;;
esac
