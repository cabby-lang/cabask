#!/bin/sh
# CabAsk's tests: its parts (tests/parts.cby: what's asked, made out
# offline), and its window run by a script with no screen, what's asked
# typed in, with pretend contacts, texts and calls (Cabby's $CABBY_CALLS and
# $CABBY_MESSAGES), CabLife's calendar in a folder of its own, and a
# pretend Gemini (tests/gemini.py):
#
#   the time; a timer (its alarm kept); an event put in CabLife's
#   calendar, and what's on that day said; a text shown first, sent only
#   on Send; a call, cancelled; a question it doesn't know offline; the
#   same question asked of Gemini (its key sent as Google wants it, never
#   written down), and a text Gemini made out, shown first.
#
#   tests/run.sh ./cabask [where-to-put-the-pictures]
set -eu
EXE=${1:-./cabask}
case $EXE in /*) ;; *) EXE=$PWD/$EXE ;; esac
SHOTS=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=$(mktemp -d)
trap 'kill $GEMINI 2>/dev/null || true; rm -rf "$WORK"' EXIT
GEMINI=""
fail() { echo "FAIL: $*"; echo "--- what it printed"; grep -v "^zone" "$WORK/out" | tail -50; exit 1; }
ok() { echo "ok   $*"; }
shot() { [ -n "$SHOTS" ] && echo "shot $SHOTS/$1.png;" || true; }
has() { grep -qF -- "$1" "$WORK/out" || fail "$2"; }
export CABBY_LOOK="$HERE/look" CABBY_SOUND=none CABASK_TELL=1 LANG=C.UTF-8
export SDL_VIDEO_DRIVER=${SDL_VIDEO_DRIVER:-offscreen}
export HOME="$WORK/home" XDG_CONFIG_HOME="$WORK/home/.config" XDG_DATA_HOME="$WORK/home/.local/share"
# (its saved things where the tests put them on a Mac too, whose own are in
# Application Support; and no keyring, a Mac's Keychain asked first: never
# someone's own key read, or sent to the pretend Gemini. Cabby 1.136.0)
export CABBY_SAVE_FOLDERS="$XDG_DATA_HOME" CABBY_KEYRING=none
export CABASK_TODAY=2026-12-29 CABASK_NOW=18:40
# (not your desktop's keyring, with your own key in it: no session bus)
unset DBUS_SESSION_BUS_ADDRESS
export XDG_RUNTIME_DIR="$WORK/run"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
# the pretend phone: Sam and Mum, no texts or calls yet
export CABBY_CALLS="$WORK/phone" CABBY_MESSAGES="$WORK/phone"
mkdir -p "$WORK/phone"
printf '1\tSam Taylor\t0412345678\tMobile\t\t1\n2\tMum\t0298765432\tHome\t\t0\n' > "$WORK/phone/contacts.tsv"
: > "$WORK/phone/calls.tsv"
: > "$WORK/phone/messages.tsv"

# where something can be tapped, as it's drawn after a script: "what|n" -> "x y"
at() {
	CABASK_ZONES=1 CABBY_GUI_SCRIPT="wait 100; $2 wait 100; close" timeout 60 "$EXE" 2>/dev/null |
		grep -F "zone |$1 " | tail -1 | awk '{print $(NF-1), $NF}'
}
# typed in and asked
say() {
	echo "text $1; key enter; wait 100;"
}
KEYS=$(at "keyboard|0" "")
[ -n "$KEYS" ] || { echo "FAIL: no keyboard button"; exit 1; }
TYPE="press 1 $KEYS; wait 50;"
run() {
	CABBY_GUI_SCRIPT="wait 100; $1 close" timeout 120 "$EXE" >"$WORK/out" 2>&1 || fail "it ran (exit $?)"
}

# its parts
cabby "$HERE/parts.cby" >"$WORK/out" 2>&1 || fail "the parts ran"
has "Set a timer for 10 minutes -> timer minutes=600" "a timer"
has "-> event words=Guitar with Sam day=2026-12-31 time=16:00 minutes=60" "an event, with a reminder"
has "remind me to call Mum at half past six -> event words=Call Mum day=2026-12-29 time=18:30 minutes=0" "a reminder: half past six, the evening's"
has "remind me in 20 minutes to take the bread out -> timer words=Take the bread out minutes=1200" "a reminder in 20 minutes"
has "Text Sam I'm running ten minutes late -> text who=Sam words=I'm running ten minutes late" "a text"
has "send a text to Mum saying see you soon -> text who=Mum words=See you soon" "a text, said the long way"
has "Wake me up at 7 -> alarm time=07:00" "an alarm: the morning's"
has "set the volume to 40 -> volume way=to level=40" "the volume"
has "How do you say see you Thursday in Latin? -> latin words=see you Thursday" "Latin"
has "who won the cricket -> unknown" "a question it doesn't know"
ok "its parts: what's asked, made out offline"

# the time; a timer; an event in CabLife's calendar; what's on Thursday
run "$TYPE $(say "what time is it") $(say "set a timer for 10 minutes") $(say "Put guitar with Sam on Thursday at four, and remind me an hour before") $(say "what's on Thursday") $(shot asked)"
has "answer: It's 6:40 pm." "the time"
has "timer 600 set" "a timer: its alarm kept (rung though CabAsk's closed)"
has "event Guitar with Sam 2026-12-31 16:00 remind 60" "the event"
grep -q '"title":"Guitar with Sam"' "$XDG_DATA_HOME/cablife/events.json" || fail "the event, in CabLife's events.json"
grep -q '"remind":60' "$XDG_DATA_HOME/cablife/events.json" || fail "its reminder, an hour before"
has "agenda 2026-12-31 1" "what's on Thursday: one thing"
has "answer: One thing on Thursday: Guitar with Sam at 4:00 pm." "what's on, said"
ls "$XDG_DATA_HOME"/alarms/* >/dev/null 2>&1 || fail "the timer's alarm, kept for the desktop's ringer"
ok "the time; a timer; an event in CabLife's calendar, and what's on"

# a text: shown first, sent only on Send
run "$TYPE $(say "text Sam I'm running ten minutes late")"
has "confirm text Sam Taylor 0412345678: I'm running ten minutes late" "the text, shown first"
[ ! -s "$WORK/phone/messages.tsv" ] || fail "a text sent before Send"
send=$(at "confirm yes|2" "$TYPE $(say "text Sam I'm running ten minutes late")")
[ -n "$send" ] || fail "no Send"
run "$TYPE $(say "text Sam I'm running ten minutes late") press 1 $send; wait 100; $(shot texted)"
has "sent 0412345678" "Send: sent"
grep -q "0412345678	I'm running ten minutes late" "$WORK/phone/messages.tsv" || fail "the text, sent to Sam"
ok "a text: shown first, sent on Send"

# a call, cancelled: no call made
cancel=$(at "confirm no|2" "$TYPE $(say "call mum")")
run "$TYPE $(say "call mum") press 1 $cancel; wait 100;"
has "confirm call Mum 0298765432" "the call, shown first"
has "cancelled" "Cancel"
[ ! -s "$WORK/phone/calls.tsv" ] || fail "a call made though it was cancelled"
ok "a call: shown first, and cancelled"

# someone who isn't a contact
run "$TYPE $(say "text Bob hello")"
has "no contact Bob" "Bob: not a contact"
ok "someone who isn't a contact, said so"

# offline, a question it doesn't know
run "$TYPE $(say "what's the capital of Australia")"
has "answer: I don't know that one offline." "offline: said it doesn't know"
ok "a question, offline: Gemini suggested"

# Gemini: the same question; and a text it made out, shown first
PORT=$((20000 + $$ % 20000))
python3 "$HERE/gemini.py" "$PORT" "$WORK/gemini.log" &
GEMINI=$!
sleep 1
mkdir -p "$XDG_CONFIG_HOME/cabask"
printf 'brain gemini\n' > "$XDG_CONFIG_HOME/cabask/settings"
mkdir -p "$XDG_DATA_HOME/cabask"
printf 'secret-key-123' > "$XDG_DATA_HOME/cabask/gemini-key"
(CABASK_GEMINI="http://127.0.0.1:$PORT" run "$TYPE $(say "what's the capital of Australia") wait 1500; $(say "let Sam know I'm running late") wait 1500; $(shot gemini)") || exit 1
grep -q "brain" "$XDG_CONFIG_HOME/cabask/settings" || fail "the settings' file"
has "answer: Canberra is the capital of Australia." "Gemini's answer"
has "confirm text Sam Taylor 0412345678: Running late, see you at five" "Gemini's text, shown first"
grep -qx "key secret-key-123" "$WORK/gemini.log" || fail "the key, in x-goog-api-key"
grep -q "turn user: what's the capital of Australia" "$WORK/gemini.log" || fail "the question, asked"
grep -rq "secret-key-123" "$XDG_DATA_HOME/cabask/gemini.log" && fail "the key written in gemini.log"
grep -q "^status 200" "$XDG_DATA_HOME/cabask/gemini.log" || fail "gemini.log: each asking written down"
ok "Gemini: a question answered, and a text shown first"
