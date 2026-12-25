# Installs the app on a test phone, looks around as a guest, and fails if it crashes.
set -u; P=earth.nanjil.app; mkdir -p docs/phone
shot() { adb exec-out screencap -p > /tmp/s.png; python3 -c "from PIL import Image; i=Image.open('/tmp/s.png').convert('RGB'); i.thumbnail((420,940)); i.save('docs/phone/$1.jpg',quality=80)"; echo "SHOT $1"; }
tap() { adb shell input tap $1 $2; sleep ${3:-5}; }
pip install -q pillow
adb install -r mobile/test-phone.apk; adb logcat -c
adb shell input keyevent KEYCODE_HOME; sleep 2; adb shell am start -W -n $P/.MainActivity; sleep 1; shot 1-start; sleep 14; shot 2-opened
adb shell input keyevent KEYCODE_BACK; sleep 4; shot 3-home
for i in 1 2 3; do adb shell input swipe 540 1800 540 500 400; sleep 3; done; shot 4-scrolled
adb shell am start -a android.intent.action.VIEW -d "naanjil://signin/?login_error=cancelled" $P; sleep 4; shot 5-signin-link
W=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); X=${W%x*}; Y=${W#*x}; echo "SIZE $W"
N=$((Y - Y * 9 / 100)); tap $((X * 57 / 100)) $N 8; shot 6-hub; tap $((X * 72 / 100)) $N 14; shot 7-map; tap $((X * 88 / 100)) $N 8; shot 8-profile
adb shell dumpsys package $P | grep -E "versionName|versionCode|targetSdk" | head -3; adb shell dumpsys activity activities | grep -m1 ResumedActivity
adb logcat -d | grep -E "FATAL EXCEPTION|E/flutter|E flutter|ANR in $P|AndroidRuntime.*$P" | head -30 > /tmp/errors.txt; cat /tmp/errors.txt
! grep -qE "FATAL EXCEPTION|ANR in" /tmp/errors.txt && adb shell pidof $P
