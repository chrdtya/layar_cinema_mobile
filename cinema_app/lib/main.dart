import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/auth_screen.dart';
import 'screens/shell.dart';
import 'state/session.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const LayarApp());
}

class LayarApp extends StatefulWidget {
  const LayarApp({super.key});

  @override
  State<LayarApp> createState() => _LayarAppState();
}

class _LayarAppState extends State<LayarApp> {
  final Session _session = Session();

  @override
  void initState() {
    super.initState();
    _session.restore();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: _session,
      child: MaterialApp(
        title: 'Layar',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Gate(),
      ),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    Widget child;
    if (!s.ready) {
      child = const _Splash(key: ValueKey('splash'));
    } else if (!s.loggedIn) {
      child = const AuthScreen(key: ValueKey('auth'));
    } else {
      child = const Shell(key: ValueKey('shell'));
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 500), child: child);
  }
}

class _Splash extends StatelessWidget {
  const _Splash({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.movie_filter_rounded, size: 54, color: C.accent),
              SizedBox(height: 14),
              Text('layar', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1.2)),
            ],
          ),
        ),
      );
}
