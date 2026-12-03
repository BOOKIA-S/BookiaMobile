import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the SIL OFL 1.1 texts of the bundled typefaces to the licenses
/// page, as the font license asks when the fonts ship inside an app.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('Literata', 'assets/fonts/OFL-Literata.txt'),
      ('Source Sans 3', 'assets/fonts/OFL-SourceSans3.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString(file));
    }
  });
}
