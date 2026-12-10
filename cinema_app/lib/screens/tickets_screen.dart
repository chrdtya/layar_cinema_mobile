import 'package:flutter/material.dart';
import '../api/api.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/pressable.dart';
import 'checkout_screen.dart';
import 'ticket_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  List<Booking>? _items;
  String? _error;
  bool _history = false;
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
      final r = await SessionScope.read(context).api.bookings();
      if (mounted) {
        setState(() {
          _items = r;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(Booking b) async {
    if (b.isPending) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CheckoutScreen(booking: b)));
    } else {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketScreen(booking: b)));
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final list = items == null
        ? <Booking>[]
        : items.where((b) => _history ? (!b.isUpcoming || b.status == 'cancelled') : (b.isUpcoming && b.status != 'cancelled')).toList();
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(22, 14, 22, 16), child: Text('My tickets', style: T.h1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(children: [_tab('Upcoming', !_history, () => setState(() => _history = false)), const SizedBox(width: 10), _tab('History', _history, () => setState(() => _history = true))]),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: RefreshIndicator(
              color: C.accent,
              onRefresh: _load,
              child: items == null
                  ? (_error != null ? ListView(children: [ErrorView(message: _error!, onRetry: _load)]) : const Center(child: CircularProgressIndicator(color: C.accent)))
                  : list.isEmpty
                      ? ListView(children: [
                          const SizedBox(height: 80),
                          const Icon(Icons.confirmation_number_outlined, size: 54, color: C.mute),
                          const SizedBox(height: 12),
                          Text(_history ? 'No past tickets yet.' : 'No upcoming tickets.\nPick a movie and grab a seat!', textAlign: TextAlign.center, style: T.body.copyWith(color: C.mute)),
                        ])
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          padding: const EdgeInsets.fromLTRB(22, 4, 22, 30),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, i) => _card(list[i]),
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(String t, bool on, VoidCallback tap) => Pressable(
        onTap: tap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(color: on ? C.accent : C.surface, borderRadius: BorderRadius.circular(100), border: Border.all(color: on ? C.accent : C.line)),
          child: Text(t, style: TextStyle(fontWeight: FontWeight.w700, color: on ? C.bg : C.mute)),
        ),
      );

  Widget _card(Booking b) {
    final m = b.movie;
    Color badge;
    String label;
    switch (b.status) {
      case 'paid':
        badge = C.green;
        label = b.isUpcoming ? 'Ready' : 'Watched';
        break;
      case 'pending':
        badge = C.accent;
        label = 'Awaiting payment';
        break;
      default:
        badge = C.red;
        label = b.status[0].toUpperCase() + b.status.substring(1);
    }
    return Pressable(
      scale: 0.98,
      onTap: () => _open(b),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line)),
        child: Row(children: [
          if (m != null) SizedBox(width: 72, child: Poster(movie: m, radius: 12, showTitle: false)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: badge.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(100)),
                child: Text(label, style: TextStyle(color: badge, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 8),
              Text(m?.title ?? 'Movie', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${dayShort(b.startsAt)}, ${b.startsAt.day} ${monthShort(b.startsAt)} · ${hm(b.startsAt)}', style: T.label.copyWith(fontSize: 13)),
              const SizedBox(height: 2),
              Text('${b.cinema} · ${b.seats}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: C.mute),
        ]),
      ),
    );
  }
}
