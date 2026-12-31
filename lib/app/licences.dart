import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the bundled typefaces to the licence page; Flutter lists the Dart
/// packages itself.
void registerAppLicences() => LicenseRegistry.addLicense(() async* {
  for (final (font, file) in [
    ('Manrope', 'OFL.txt'),
    ('OpenDyslexic', 'OpenDyslexic-LICENSE.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([
      font,
    ], await rootBundle.loadString('assets/fonts/$file'));
  }
});
