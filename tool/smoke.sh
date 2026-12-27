set -e
adb install build/app/outputs/flutter-apk/app-release.apk
adb logcat -c
adb shell am start -W -n com.emretiryaki.splitpay/.MainActivity
sleep 15
adb exec-out screencap -p > docs/smoke1.png
SIZE=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${SIZE%x*}; H=${SIZE#*x}; echo "size $W $H"
adb shell uiautomator dump /sdcard/ui.xml >/dev/null; adb shell cat /sdcard/ui.xml > /tmp/ui.xml
B=$(grep -oE 'content-desc="Demoyu aç"[^>]*bounds="[^"]*"' /tmp/ui.xml | grep -oE '[0-9]+' | tail -4 | tr '\n' ' '); echo "button $B"
set -- $B; adb shell input tap $(( ($1+$3)/2 )) $(( ($2+$4)/2 ))
sleep 6
adb exec-out screencap -p > docs/smoke2.png
adb shell pidof com.emretiryaki.splitpay
adb logcat -d | grep -E 'flutter|FATAL|AndroidRuntime' | tail -20 || true
