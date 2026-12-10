import 'package:flutter/material.dart';
import '../api/api.dart';
import '../config.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/pressable.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Profile? _p;
  int _version = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final v = SessionScope.of(context).ticketsVersion;
    if (v != _version) {
      _version = v;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final p = await SessionScope.read(context).api.me();
      if (mounted) setState(() => _p = p);
    } on ApiException catch (_) {}
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: const Text('Log out?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Stay', style: TextStyle(color: C.ink))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Log out', style: TextStyle(color: C.red))),
        ],
      ),
    );
    if (ok == true && mounted) await SessionScope.read(context).logout();
  }

  @override
  Widget build(BuildContext context) {
    final u = SessionScope.of(context).user;
    final initials = (u?.name ?? '?').split(' ').where((e) => e.isNotEmpty).take(2).map((e) => e[0].toUpperCase()).join();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        children: [
          const Text('Profile', style: T.h1),
          const SizedBox(height: 24),
          Row(children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [C.accent, Color(0xFFFF8A4C)])),
              alignment: Alignment.center,
              child: Text(initials, style: const TextStyle(color: C.bg, fontSize: 24, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u?.name ?? '', style: T.h2),
                const SizedBox(height: 4),
                Text(u?.email ?? '', style: T.label.copyWith(fontSize: 13)),
                if ((u?.phone ?? '').isNotEmpty) Text(u!.phone!, style: T.label.copyWith(fontSize: 13)),
              ]),
            ),
          ]),
          const SizedBox(height: 24),
          Row(children: [
            _stat('Tickets bought', _p == null ? '–' : '${_p!.tickets}'),
            const SizedBox(width: 12),
            _stat('Total spent', _p == null ? '–' : rupiah(_p!.spent)),
          ]),
          const SizedBox(height: 26),
          _tile(Icons.notifications_none_rounded, 'Notifications', 'Showtime reminders'),
          _tile(Icons.payment_rounded, 'Payment methods', 'GoPay, OVO, DANA, QRIS, card'),
          _tile(Icons.help_outline_rounded, 'Help centre', 'FAQ and contact'),
          _tile(Icons.dns_outlined, 'API server', AppConfig.baseUrl),
          const SizedBox(height: 14),
          Pressable(
            scale: 0.98,
            onTap: _logout,
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18), border: Border.all(color: C.red.withValues(alpha: 0.4))),
              child: const Text('Log out', style: TextStyle(color: C.red, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String a, String b) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.toUpperCase(), style: T.caps.copyWith(fontSize: 10)),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(b, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          ]),
        ),
      );

  Widget _tile(IconData i, String t, String s) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        child: Row(children: [
          Icon(i, color: C.accent),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: const TextStyle(fontWeight: FontWeight.w600)), Text(s, style: T.label)])),
          const Icon(Icons.chevron_right_rounded, color: C.mute),
        ]),
      );
}
