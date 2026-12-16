# AGENTS.md - Phoniebox (draft v0.2)

Status: draft. Extend later. Clarify before coding. Plan before coding. Keep it simple.

## Goal
Improve an existing Phoniebox (RPi-Jukebox-RFID V2): a faster, nicer mobile web app, and phone-to-box playback over Bluetooth. No Spotify.

## Current setup (working, do not break)
- Pi Zero 2 WH, Raspberry Pi OS Bullseye 32-bit
- Software: RPi-Jukebox-RFID V2 in `~/RPi-Jukebox-RFID`
- Sound: WM8960 sound card, shared ALSA `dmix` in `/etc/asound.conf`
- MPD runs as root, default ALSA output
- RFID reader RC522 on GPIO
- Buttons on GPIO, already configured as wanted. Do not change.
- Access: home WiFi and Tailscale

## Running services
| Service | Job | Plan |
|---|---|---|
| `mpd` | Audio player | Keep |
| `phoniebox-rfid-reader` | Cards start playback | Keep |
| `phoniebox-gpio-control` | Buttons | Keep, do not touch |
| `lighttpd` | Serves old PHP web app (`htdocs`) | Replace later |
| `bluetooth`, `bluealsa` | Bluetooth speaker (phone to box) | Done |
| `bluealsa-aplay` | Plays phone audio to speaker | Done |
| `bt-pause-mpd` | Last source to start wins (phone or MPD) | Done |

## Scope
In:
- New web app: fast, mobile first, simple. Controls MPD (play, pause, next, previous, volume, library). Manage RFID card mapping.
- Bluetooth pairing mode button in the web app
- Keep everything else as is

Out:
- Spotify (never), YouTube, podcasts, AirPlay, Google Cast
- Changes to GPIO buttons or RFID reader behaviour
- Accounts, cloud

## Decisions
- Phone audio: Bluetooth only (A2DP sink via BlueALSA, built from source). Google Cast and AirPlay were rejected: no good Pi receiver for Cast, and Android app support for AirPlay is unreliable.
- Keep Phoniebox V2 and replace only the web app (`htdocs`). Do not rewrite from scratch.
- Build the new web app next to the old one on another port. Switch only when ready.

## Requirements
- Fast: UI feels instant, few round trips, runs well on a Pi Zero 2 (about 400 MB RAM free)
- Mobile first, plain HTML and JavaScript, no heavy frameworks
- Simple: few features, few dependencies

## Rules for agents
- Clarify before coding. Plan before coding.
- Give small steps and wait for the output before the next one.
- Work on a git branch. Take a backup before changes.
- Do not add features not listed in Scope.
- Do not touch the GPIO or RFID services without asking.
- Memory is tight. Avoid heavy tools. Build with `make -j1`.
- Every change needs an undo step. Log it in `changelog.txt`.

## Open questions
1. Web app tech: keep PHP on lighttpd, or a small Python/Node service? How does the old app talk to MPD today?
2. Which screens does the new app need first (player, library, RFID cards, Bluetooth)?
3. Should the web app need a password?
4. Fix the typo `dyoverlay=disable-bt` in `/boot/config.txt`? Bluetooth is now in use, so remove the line.
5. Is the repo under git yet? Strip-down of unused folders (`docs`, `ci`, `tests`, `misc`, Spotify files) is still to do.
