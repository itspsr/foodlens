#!/bin/bash
set -euo pipefail
: "${UPLOAD_STORE:?Absolute path to JKS required}" "${UPLOAD_ALIAS:?Alias required}" "${STORE_PASSWORD:?Store password required}" "${KEY_PASSWORD:?Key password required}"
API_URL=${API_URL:-}
if [[ -n "$API_URL" ]]; then
[[ "$API_URL" =~ ^https://[a-zA-Z0-9.-]+(:[0-9]+)?$ ]]
curl --fail --silent "$API_URL/health" | python3 -c 'import json,sys; assert json.load(sys.stdin)["ready"] is True'
fi
flutter analyze --no-fatal-infos
flutter test
buildfile=android/app/build.gradle.kts
backup=$(mktemp)
cp "$buildfile" "$backup"
trap 'cp "$backup" "$buildfile"; rm "$backup"' EXIT
python3 - <<'PY'
from pathlib import Path
p=Path('android/app/build.gradle.kts')
s=p.read_text()
assert 'signingConfigs.getByName("debug")' in s
s=s.replace('buildTypes {','''signingConfigs {
        create("upload") {
            storeFile = file(System.getenv("UPLOAD_STORE"))
            storePassword = System.getenv("STORE_PASSWORD")
            keyAlias = System.getenv("UPLOAD_ALIAS")
            keyPassword = System.getenv("KEY_PASSWORD")
        }
    }
    buildTypes {''',1).replace('signingConfigs.getByName("debug")','signingConfigs.getByName("upload")')
p.write_text(s)
PY
flutter build appbundle --release --dart-define=API_URL="$API_URL"
bundle=build/app/outputs/bundle/release/app-release.aab
jarsigner -verify "$bundle" | grep 'jar verified'
keytool -exportcert -alias "$UPLOAD_ALIAS" -keystore "$UPLOAD_STORE" -storepass:env STORE_PASSWORD -rfc | openssl x509 -fingerprint -sha256 -noout > /tmp/foodlens-expected-$$
keytool -printcert -rfc -jarfile "$bundle" | openssl x509 -fingerprint -sha256 -noout | diff /tmp/foodlens-expected-$$ -
rm /tmp/foodlens-expected-$$
sha256sum "$bundle"
