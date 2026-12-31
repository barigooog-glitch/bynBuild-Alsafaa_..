#!/usr/bin/env bash
# ينشئ مفتاح التوقيع مرة واحدة فقط، خارج مجلد المشروع. شغّله في Codespaces أو أي جهاز فيه Java.
set -euo pipefail
out="$HOME/alsafa-signing"
if [ -e "$out/alsafa.jks" ]; then
  echo "المفتاح موجود في $out ولن يُستبدل."
  exit 1
fi
umask 077
mkdir -p "$out"
pass=$(openssl rand -hex 24)
keytool -genkeypair -keystore "$out/alsafa.jks" -storetype PKCS12 -alias alsafa \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=AL SAFA" \
  -storepass "$pass" -keypass "$pass"
base64 -w0 "$out/alsafa.jks" > "$out/KEYSTORE_BASE64.txt"
cat > "$out/secrets.txt" <<EOT
KEYSTORE_PASSWORD=$pass
KEY_PASSWORD=$pass
KEY_ALIAS=alsafa
KEYSTORE_BASE64 = محتوى الملف KEYSTORE_BASE64.txt
EOT
echo "تم. الملفات في: $out"
echo "احفظ نسخة منها خارج GitHub: ضياع المفتاح يعني استحالة تحديث التطبيق المثبت."
