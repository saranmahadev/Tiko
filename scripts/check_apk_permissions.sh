#!/usr/bin/env bash
# Lists the permissions a built APK declares and fails on a forbidden one.
# Usage: scripts/check_apk_permissions.sh path/to/app-release.apk
set -euo pipefail
apk="${1:?apk path}"
aapt2="$(ls "${ANDROID_HOME:-/opt/android}"/build-tools/*/aapt2 2>/dev/null | tail -1)"
dump="$("$aapt2" dump permissions "$apk")"
perms="$(echo "$dump" | sed -n "s/^uses-permission: name='\([^']*\)'.*/\1/p")"
echo "$perms"
bad=0
for p in INTERNET ACCESS_NETWORK_STATE ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION READ_CONTACTS READ_SMS RECEIVE_SMS READ_CALL_LOG CAMERA RECORD_AUDIO SCHEDULE_EXACT_ALARM USE_EXACT_ALARM AD_ID; do
  if echo "$perms" | grep -q "\.$p\$"; then echo "FORBIDDEN: $p"; bad=1; fi
done
exit $bad
