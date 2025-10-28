import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static final String wlAtomsApiUrl = dotenv.get(
    'WL_ATOMS_API_URL',
    fallback: '',
  );

  static Uint8List? wlAtomsSslCertificate;

  static final String sentryDSN = dotenv.get('SENTRY_DSN', fallback: '');

  static Future<void> load() async {
    await _loadSslCertificate();
  }

  static Future<void> _loadSslCertificate() async {
    final String path = dotenv.get('WL_ATOMS_SSL_CERTIFICATE', fallback: '');

    if (path.isEmpty) {
      wlAtomsSslCertificate = null;
      return;
    }

    try {
      final data = await rootBundle.load(path);
      wlAtomsSslCertificate = data.buffer.asUint8List();
    } catch (e) {
      wlAtomsSslCertificate = null;
      return;
    }
  }
}
