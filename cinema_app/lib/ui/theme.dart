import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF0B0A10);
  static const surface = Color(0xFF16141E);
  static const surfaceHi = Color(0xFF211E2C);
  static const line = Color(0x1AFFFFFF);
  static const ink = Color(0xFFF4F1EA);
  static const mute = Color(0xFF8E8A9C);
  static const accent = Color(0xFFFFC94D); // marquee gold
  static const red = Color(0xFFFF5D5D);
  static const green = Color(0xFF4ADE9B);
  static const sweet = Color(0xFFFF7EB6);
}

class T {
  static const h1 = TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -1, color: C.ink, height: 1.1);
  static const h2 = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: C.ink);
  static const body = TextStyle(fontSize: 15, color: C.ink, height: 1.45);
  static const label = TextStyle(fontSize: 12.5, color: C.mute, fontWeight: FontWeight.w500);
  static const caps = TextStyle(fontSize: 11, color: C.mute, fontWeight: FontWeight.w700, letterSpacing: 1.4);
}

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: base.colorScheme.copyWith(primary: C.accent, secondary: C.accent, surface: C.surface, error: C.red),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.surfaceHi, contentTextStyle: TextStyle(color: C.ink)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.surface,
      hintStyle: const TextStyle(color: C.mute),
      labelStyle: const TextStyle(color: C.mute),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.accent)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.red)),
    ),
  );
}

String rupiah(num v) {
  final s = v.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp$b';
}

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String dayShort(DateTime d) => _days[d.weekday - 1];
String monthShort(DateTime d) => _months[d.month - 1];
String hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String fullDate(DateTime d) => '${dayShort(d)}, ${d.day} ${monthShort(d)} ${d.year}';

void toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: error ? C.red : C.green, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg)),
      ]),
    ));
}
