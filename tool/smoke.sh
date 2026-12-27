adb install build/app/outputs/flutter-apk/app-release.apk
adb logcat -c
adb shell am start -W -n com.emretiryaki.splitpay/.MainActivity
sleep 15
adb exec-out screencap -p > docs/smoke1.png
adb shell wm size
adb shell input tap 540 2150
sleep 6
adb exec-out screencap -p > docs/smoke2.png
adb shell pidof com.emretiryaki.splitpay
