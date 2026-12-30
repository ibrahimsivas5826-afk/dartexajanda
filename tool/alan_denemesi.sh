#!/bin/bash
# Sanal telefonda gerçek alan denemesi: uzakta aç -> eve gel -> çık. Uygulama arka planda kapalıyken.
P=com.simsek.datex.deneme
HOME_LL="28.9700 41.0100"; AWAY_LL="29.0600 41.0600"
fix(){ for i in $(seq 1 ${2:-3}); do adb emu geo fix $1 >/dev/null; sleep 2; done; }
notes(){ adb shell dumpsys notification --noredact | grep -A60 "pkg=$P" | grep -E "android.title=|android.text=|channel=|flags=" | sort | uniq -c; }
state(){ adb shell run-as $P cat shared_prefs/dartex_places.xml | sed 's/&quot;/"/g' | grep -v config; }
waitfor(){ # metin, sınır(sn), konum
  for i in $(seq 1 $(( $2 / 10 ))); do fix "$3" 2; sleep 6
    if adb shell dumpsys notification --noredact | grep -q "$1"; then echo "GELDI: '$1' yaklasik $((i*10)) sn"; return 0; fi
  done; echo "GELMEDI: '$1'"; return 1; }

adb install -g -r "$1" || exit 1
adb shell settings put secure location_mode 3
for x in ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION ACCESS_BACKGROUND_LOCATION POST_NOTIFICATIONS; do adb shell pm grant $P android.permission.$x; done
cat > /tmp/F.xml <<'X'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
<string name="flutter.places">[{&quot;id&quot;:51,&quot;name&quot;:&quot;Ev&quot;,&quot;icon&quot;:&quot;home&quot;,&quot;lat&quot;:41.01,&quot;lng&quot;:28.97,&quot;r&quot;:150.0,&quot;on&quot;:true}]</string>
<string name="flutter.place_tasks">[{&quot;id&quot;:61,&quot;place&quot;:51,&quot;title&quot;:&quot;COPU CIKAR&quot;,&quot;when&quot;:&quot;enter&quot;,&quot;once&quot;:true,&quot;alarm&quot;:true},{&quot;id&quot;:62,&quot;place&quot;:51,&quot;title&quot;:&quot;ANAHTARI AL&quot;,&quot;when&quot;:&quot;exit&quot;,&quot;once&quot;:false,&quot;alarm&quot;:false}]</string>
</map>
X
adb push /tmp/F.xml /data/local/tmp/F.xml >/dev/null
adb shell "run-as $P mkdir -p shared_prefs; cat /data/local/tmp/F.xml | run-as $P sh -c 'cat > shared_prefs/FlutterSharedPreferences.xml'"
fix "$AWAY_LL" 5
adb shell am start -W -n $P/com.simsek.datex.MainActivity | grep -E "Status|TotalTime"
fix "$AWAY_LL" 15
echo "== acilis sonrasi"; state; adb logcat -d | grep -iE "DartexYer|FATAL|AndroidRuntime" | tail -20
adb exec-out screencap -p > acilis.png
if notes | grep -q "COPU\|ANAHTAR"; then echo "HATA: uzaktayken caldi"; exit 1; fi
adb shell input keyevent HOME; sleep 2; adb shell am kill $P; sleep 1
echo "surec: $(adb shell pidof $P || echo kapali)"
R=0
waitfor "COPU CIKAR" 420 "$HOME_LL" || R=1; notes; state
if [ $R = 0 ]; then waitfor "ANAHTARI AL" 420 "$AWAY_LL" || R=1; notes; state; fi
adb logcat -d | grep -iE "DartexYer|FATAL|AndroidRuntime" | tail -20
exit $R
