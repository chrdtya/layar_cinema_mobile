import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/api.dart';
import '../models/models.dart';

/// Holds the API client and the logged-in user; persists the token.
class Session extends ChangeNotifier {
  final Api api = Api();
  AppUser? user;
  bool ready = false;

  /// Bumped after a purchase so the tickets tab knows to reload.
  int ticketsVersion = 0;

  bool get loggedIn => user != null;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token != null) {
      api.token = token;
      try {
        user = (await api.me()).user;
      } catch (_) {
        api.token = null;
        await prefs.remove('token');
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _save(AuthResult r) async {
    api.token = r.token;
    user = r.user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', r.token);
    notifyListeners();
  }

  Future<void> login(String email, String password) async => _save(await api.login(email, password));

  Future<void> register(String name, String email, String phone, String password) async =>
      _save(await api.register(name: name, email: email, phone: phone.isEmpty ? null : phone, password: password));

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {}
    api.token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    notifyListeners();
  }

  void ticketsChanged() {
    ticketsVersion++;
    notifyListeners();
  }
}

class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({super.key, required Session session, required super.child}) : super(notifier: session);
  static Session of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;
  static Session read(BuildContext context) => context.getInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}
