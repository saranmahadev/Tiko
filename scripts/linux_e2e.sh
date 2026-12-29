#!/usr/bin/env bash
# Runs the app and its test suites on the Linux desktop engine, much faster
# than an Android emulator. The linux/ folder is made in a throwaway copy, so
# the project stays Android only. Needs libgtk-3-dev, libsecret-1-dev and xvfb.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=${TIKO_LINUX_DIR:-/tmp/tiko-linux}
mkdir -p "$work"
# Files removed from the project must not linger in the copy. Only the Linux
# runner and the build caches are worth keeping.
find "$work" -mindepth 1 -maxdepth 1 \
  ! -name linux ! -name build ! -name .dart_tool -exec rm -rf {} +
(cd "$root" && tar --exclude=./build --exclude=./.dart_tool --exclude=./android/.gradle --exclude=./.git -cf - .) |
  tar -xf - -C "$work"
cd "$work"
[ -d linux ] || flutter create --platforms=linux --project-name tiko . >/dev/null
flutter pub get >/dev/null
# Every widget and unit suite, gathered into one file so it builds once.
mkdir -p integration_test
{
  echo "import 'package:integration_test/integration_test.dart';"
  i=0
  for f in $(cd test && ls ./*/*_test.dart | sed 's#^\./##'); do
    echo "import '../test/$f' as s$((i++));"
  done
  echo 'void main() {'
  echo '  IntegrationTestWidgetsFlutterBinding.ensureInitialized();'
  for ((n = 0; n < i; n++)); do echo "  s$n.main();"; done
  echo '}'
} >integration_test/all_test.dart

# The real app, with its encrypted database on disk.
sed "s#'\.\./support/#'../test/support/#" test/e2e_linux/app_e2e.dart \
  >integration_test/app_e2e_test.dart

status=0
for f in integration_test/app_e2e_test.dart integration_test/all_test.dart; do
  echo "== $f"
  xvfb-run -a flutter test "$f" -d linux || status=1
done
exit $status
