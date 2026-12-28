import 'dart:io';

/// Permissions that must never appear in Tiko's release manifest.
const forbiddenPermissions = [
  'android.permission.INTERNET',
  'android.permission.ACCESS_NETWORK_STATE',
  'android.permission.ACCESS_FINE_LOCATION',
  'android.permission.ACCESS_COARSE_LOCATION',
  'android.permission.READ_CONTACTS',
  'android.permission.READ_CALENDAR',
  'android.permission.CAMERA',
  'android.permission.RECORD_AUDIO',
  'android.permission.SCHEDULE_EXACT_ALARM',
  'android.permission.USE_EXACT_ALARM',
  'com.google.android.gms.permission.AD_ID',
];

/// Returns the forbidden permissions declared in [manifestXml].
List<String> findForbiddenPermissions(String manifestXml) {
  final declared = RegExp(r'<uses-permission[^>]*android:name="([^"]+)"')
      .allMatches(manifestXml)
      .map((m) => m.group(1)!)
      .toSet();
  return [
    for (final p in forbiddenPermissions)
      if (declared.contains(p)) p,
  ];
}

void main(List<String> args) {
  final path = args.isEmpty
      ? 'android/app/src/main/AndroidManifest.xml'
      : args.first;
  final found = findForbiddenPermissions(File(path).readAsStringSync());
  for (final p in found) {
    stderr.writeln('$path: forbidden permission $p');
  }
  if (found.isNotEmpty) exit(1);
  stdout.writeln('manifest ok');
}
