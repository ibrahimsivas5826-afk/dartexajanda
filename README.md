# DartexAjanda

Kişisel ajanda, alınacaklar listesi, şifre kasası ve galeri (Flutter, Android).

- Paket adı: `com.simsek.datex` (Play Store'daki uygulamayla aynı; değişmemeli)
- Sürüm: `pubspec.yaml` içindeki `version: 1.1.1+15` (+ sonrası = sürüm kodu, her Play yüklemesinde artmalı)
- Derleme: GitHub > Actions > "DartexAjanda AAB derle" > Run workflow
- Reklam kimlikleri: GitHub > Settings > Secrets and variables > Actions > **Variables**
  (`ADMOB_APP_ID`, `ADMOB_BANNER_ID`, `ADMOB_INTERSTITIAL_ID`). Verilmezse reklamlar kapalı kalır.
- İmza sırları (Secrets): `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS`
