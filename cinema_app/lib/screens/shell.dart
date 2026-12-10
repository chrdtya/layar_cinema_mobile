import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ui/theme.dart';
import 'movies_screen.dart';
import 'profile_screen.dart';
import 'tickets_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  static void goToTickets(BuildContext context) => context.findAncestorStateOfType<_ShellState>()?.select(1);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  void select(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: const [MoviesScreen(), TicketsScreen(), ProfileScreen()]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: C.surface, border: Border(top: BorderSide(color: C.line))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _item(0, Icons.local_movies_outlined, Icons.local_movies_rounded, 'Movies'),
                _item(1, Icons.confirmation_number_outlined, Icons.confirmation_number_rounded, 'Tickets'),
                _item(2, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData off, IconData on, String label) {
    final sel = i == _tab;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => select(i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(duration: const Duration(milliseconds: 250), scale: sel ? 1.1 : 1, child: Icon(sel ? on : off, color: sel ? C.accent : C.mute)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: sel ? C.accent : C.mute)),
          ],
        ),
      ),
    );
  }
}
