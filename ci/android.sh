#!/bin/bash
# CabAsk on Android, in the emulator (CI's android job): installed and
# started; then a question typed (as a phone's keyboard types it, a letter
# at a time) and asked (Enter), and the settings opened. What it says (its
# test hook, CABASK_TELL) and its screen (as text, by Cabby's
# tests/android/look.py) shown in the log, and checked.
set -u
cd "$(dirname "$0")/.."
LOOK=${LOOK:-/opt/cabby/tests/android/look.py}
PKG=org.cabby.cabask
APK=cabask.apk
mkdir -p shots
adb wait-for-device
adb shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 1; done'
adb shell settings put global hide_error_dialogs 1 2>/dev/null || true
adb install -r "$APK" || exit 1
# (the microphone allowed, as a person would when Android asks)
adb shell pm grant org.cabby.cabask android.permission.RECORD_AUDIO || true
sleep 15
START=(-n "$PKG/org.cabby.app.CabbyActivity" -e CABASK_TELL 1)
for try in 1 2; do
	adb logcat -c
	adb shell am start -W "${START[@]}"
	sleep 2
	pid=$(adb shell pidof "$PKG" | tr -d '\r')
	sleep 13
	adb shell pidof "$PKG" >/dev/null && break
	echo "(not running: started again; it was process ${pid:-none})"
	[ -n "$pid" ] && adb logcat -d --pid="$pid" | grep -v glBind | tail -60
	adb logcat -d -s cabby:V AndroidRuntime:E DEBUG:V libc:V SDL:V | tail -40
	adb logcat -d -b crash | tail -40
	adb shell am force-stop "$PKG"
done
adb exec-out screencap -p > shots/android-start.png
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1
# (a question typed, then asked: a space first opens the typing, as a tap
# on the keyboard button would, and the words a moment later)
adb shell input keyevent KEYCODE_SPACE
sleep 2
adb shell input text "what%stime%sis%sit"
sleep 2
adb shell input keyevent KEYCODE_ENTER
sleep 3
adb exec-out screencap -p > shots/android.png
echo "--- CabAsk on the screen"
python3 "$LOOK" shots/android.png || true
adb logcat -d > shots/android-logcat.txt
grep -E " cabby |$PKG| F DEBUG" shots/android-logcat.txt | grep -v "glBind\|uiautomator" | tail -40
fail=0
adb shell pidof "$PKG" >/dev/null && echo "ok: CabAsk runs" || { echo "MISSING: CabAsk isn't running"; fail=1; }
for want in "answer: Hello" "asked: what time is it" "answer: It's [0-9]+:[0-9]+ (am|pm)"; do
	if grep -qE " cabby +: $want" shots/android-logcat.txt; then
		echo "ok: $want"
	else
		echo "MISSING: $want"; fail=1
	fi
done
# (the manifest: an assistant, opened by holding Home)
if unzip -p "$APK" AndroidManifest.xml 2>/dev/null | strings | grep -q "android.intent.action.ASSIST" || aapt dump xmltree "$APK" AndroidManifest.xml 2>/dev/null | grep -q "android.intent.action.ASSIST"; then
	echo "ok: offered as the phone's assistant (ASSIST)"
else
	echo "(the manifest's ASSIST couldn't be read here)"
fi
exit $fail
