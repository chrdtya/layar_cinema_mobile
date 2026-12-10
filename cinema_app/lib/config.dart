import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Where the Laravel API runs.
///
/// * iOS simulator / macOS / web: 127.0.0.1 reaches your Mac.
/// * Android emulator: 10.0.2.2 is the host machine.
/// * Real phone: put your laptop's LAN IP here, e.g. http://192.168.1.10:8000/api,
///   and start Laravel with `php artisan serve --host=0.0.0.0`.
class AppConfig {
  static const String? override = null; // e.g. 'http://192.168.1.10:8000/api'

  static String get baseUrl {
    if (override != null) return override!;
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:8000/api';
    return 'http://127.0.0.1:8000/api';
  }
}
