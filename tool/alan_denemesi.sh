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
adb shell am start-foreground-service -n $P/com.simsek.datex.DebugGps
sleep 3
adb exec-out screencap -p > acilis.png
if notes | grep -q "COPU\|ANAHTAR"; then echo "HATA: uzaktayken caldi"; exit 1; fi
adb shell input keyevent HOME; sleep 3; M=$(adb shell pidof $P); [ -n "$M" ] && adb shell run-as $P kill -9 $M; sleep 2
echo "ana surec: $(adb shell pidof $P || echo kapali)"; adb shell ps -A | grep $P
gms(){ adb shell dumpsys activity service com.google.android.gms/com.google.android.location.internal.GoogleLocationManagerService 2>/dev/null | grep -iE -A25 "geofenc" | cut -c1-200 | head -${1:-60}; }
open_app(){ adb shell am force-stop $P; sleep 2; adb shell am start -n $P/com.simsek.datex.MainActivity >/dev/null; sleep 5; adb shell am start-foreground-service -n $P/com.simsek.datex.DebugGps >/dev/null; }
R=0
echo "== 1) arka planda, uygulama acilmadan eve gelis"
if waitfor "COPU CIKAR" 300 "$HOME_LL"; then echo "ARKA PLAN GIRIS: TAMAM"; else
  echo "ARKA PLAN GIRIS: gelmedi"; adb shell dumpsys location | grep -iE "last location|gps provider" -A3 | head -20
  echo "== 1b) evdeyken uygulama acilinca kacan varis yakalaniyor mu"
  fix "$HOME_LL" 5; open_app; waitfor "COPU CIKAR" 120 "$HOME_LL" && echo "YAKALAMA GIRIS: TAMAM" || R=1
fi
notes; state
adb shell input keyevent HOME
echo "== 2) cikis"
if waitfor "ANAHTARI AL" 300 "$AWAY_LL"; then echo "ARKA PLAN CIKIS: TAMAM"; else
  echo "ARKA PLAN CIKIS: gelmedi"; fix "$AWAY_LL" 5; open_app
  waitfor "ANAHTARI AL" 120 "$AWAY_LL" && echo "YAKALAMA CIKIS: TAMAM" || R=1
fi
notes; state
adb logcat -d | grep -iE "DartexYer|FATAL|geofenc" | tail -30 | cut -c1-250
exit $R
