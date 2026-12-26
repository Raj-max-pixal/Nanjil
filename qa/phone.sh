# Installs the app on a test phone, looks around as a guest, and fails if it crashes.
set -u; T=${1:-new}; P=earth.nanjil.app; mkdir -p docs/phone
shot() { adb exec-out screencap -p > /tmp/s.png; python3 -c "from PIL import Image; i=Image.open('/tmp/s.png').convert('RGB'); i.thumbnail((420,940)); i.save('docs/phone/$T-$1.jpg',quality=80)"; echo "SHOT $1"; }
tap() { adb shell input tap $1 $2; sleep ${3:-5}; }
pip install -q pillow
adb install -r mobile/test-phone.apk; adb shell pm grant $P android.permission.POST_NOTIFICATIONS 2>/dev/null; adb logcat -c
adb shell input keyevent KEYCODE_HOME; sleep 2; adb shell am start -W -n $P/.MainActivity; sleep 1; shot 1-start; sleep 14; shot 2-opened
adb shell input keyevent KEYCODE_BACK; sleep 4; shot 3-home
for i in 1 2 3; do adb shell input swipe 540 1800 540 500 400; sleep 3; done; shot 4-scrolled
[ $T = new ] && { adb shell am start -a android.intent.action.VIEW -d "naanjil://signin/?login_error=cancelled" $P; sleep 4; shot 5-signin-link; }
W=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); X=${W%x*}; Y=${W#*x}; echo "SIZE $W"
N=$((Y - Y * 9 / 100)); tap $((X * 57 / 100)) $N 8; shot 6-hub; tap $((X * 72 / 100)) $N 14; shot 7-map; tap $((X * 88 / 100)) $N 8; shot 8-profile
if [ $T = new ]; then
  adb shell am force-stop $P; adb shell am start -W -n $P/.MainActivity; sleep 9; adb shell input keyevent KEYCODE_BACK; sleep 3
  tap $((X * 72 / 100)) $((Y * 565 / 1000)) 12; shot 9-statue; adb shell dumpsys activity activities | grep -m1 ResumedActivity
fi
if [ $T = new ]; then
  # An alert from a pretend server on this machine must arrive while the app is closed, and open the right page.
  mkdir -p /tmp/srv; python3 qa/pretend_alerts.py > /tmp/srv/log.txt 2>&1 < /dev/null &
  trap "kill $!" EXIT; sleep 1
  adb root; sleep 5; adb wait-for-device; adb reverse tcp:9009 tcp:9009
  adb shell input keyevent KEYCODE_HOME; sleep 2; adb shell am kill $P; sleep 2
  echo '<?xml version="1.0" encoding="utf-8" standalone="yes" ?><map><string name="key">test</string><string name="server">http://localhost:9009</string><string name="after">2026-01-01T00:00:00Z</string><boolean name="wanted" value="true" /><boolean name="asked" value="true" /></map>' > /tmp/alerts.xml
  adb push /tmp/alerts.xml /data/local/tmp/a.xml; adb shell "ls -l /data/data/$P/shared_prefs; cat /data/local/tmp/a.xml > /data/data/$P/shared_prefs/alerts.xml"
  # The app looks again only after 15 minutes, so the phone's clock is moved on.
  adb shell settings put global auto_time 0; adb shell 'date @$(( $(date +%s) + 1500 ))'
  for id in $(adb shell dumpsys jobscheduler $P | grep -oE "JOB [^ ]*#[^ ]*/[0-9]+" | grep -oE "[0-9]+$" | sort -u); do echo "JOB $id"; adb shell cmd jobscheduler run -f $P $id; adb shell cmd jobscheduler run -f -n androidx.work.systemjobscheduler $P $id; done
  sleep 12; cat /tmp/srv/log.txt; adb shell cmd statusbar expand-notifications; sleep 4; shot 10-alert
  adb shell uiautomator dump /sdcard/u.xml > /dev/null; adb shell cat /sdcard/u.xml > /tmp/u.xml
  B=$(grep -oE 'text="Blood needed"[^>]*bounds="[^"]*"' /tmp/u.xml | head -1 | grep -oE '[0-9]+' | tail -4 | tr '\n' ' ')
  [ -n "$B" ] || { echo "NO ALERT"; adb shell dumpsys notification --noredact | grep -A3 $P | head; exit 1; }
  set -- $B; tap $((($1 + $3) / 2)) $((($2 + $4) / 2)) 14; shot 11-alert-page
fi
adb shell dumpsys package $P | grep -E "versionName|versionCode|targetSdk" | head -3; adb shell dumpsys activity activities | grep -m1 ResumedActivity
adb logcat -d | grep -E "FATAL EXCEPTION|E/flutter|E flutter|ANR in $P|AndroidRuntime.*$P" | head -30 > /tmp/errors.txt; cat /tmp/errors.txt
! grep -qE "FATAL EXCEPTION|ANR in" /tmp/errors.txt && { adb shell pidof $P || [ $T = new ]; }
