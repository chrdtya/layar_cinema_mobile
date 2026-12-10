import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/pressable.dart';
import 'ticket_screen.dart';

class PayMethod {
  const PayMethod(this.id, this.name, this.icon, this.color);
  final String id;
  final String name;
  final IconData icon;
  final Color color;
}

const payMethods = [
  PayMethod('gopay', 'GoPay', Icons.account_balance_wallet_rounded, Color(0xFF00AED6)),
  PayMethod('ovo', 'OVO', Icons.account_balance_wallet_rounded, Color(0xFF8A4FFF)),
  PayMethod('dana', 'DANA', Icons.account_balance_wallet_rounded, Color(0xFF118EEA)),
  PayMethod('qris', 'QRIS', Icons.qr_code_2_rounded, Color(0xFFE5242B)),
  PayMethod('card', 'Credit / debit card', Icons.credit_card_rounded, Color(0xFFFFC94D)),
];

/// Pops `true` when the booking is paid (so the seat screen can close too).
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.booking});
  final Booking booking;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late Booking _b = widget.booking;
  String _method = 'gopay';
  bool _paying = false;
  Timer? _timer;
  Duration _left = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tick() {
    final exp = _b.expiresAt;
    final left = exp == null ? Duration.zero : exp.difference(DateTime.now());
    setState(() => _left = left.isNegative ? Duration.zero : left);
    if (left.isNegative) _timer?.cancel();
  }

  bool get _expired => _left == Duration.zero;

  Future<void> _pay() async {
    final s = SessionScope.read(context);
    setState(() => _paying = true);
    try {
      // fake processing delay so the payment feels real
      await Future.delayed(const Duration(milliseconds: 900));
      final paid = await s.api.pay(_b.id, _method);
      HapticFeedback.heavyImpact();
      s.ticketsChanged();
      if (!mounted) return;
      _timer?.cancel();
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TicketScreen(booking: paid, fresh: true)));
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      toast(context, e.message, error: true);
      if (e.status == 410) setState(() => _left = Duration.zero);
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<bool> _confirmLeave() async {
    if (_expired) return true;
    final leave = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Release your seats?', style: T.h2),
            const SizedBox(height: 8),
            Text('Seats ${_b.seats} are held for you. If you leave, other people can book them.', style: T.body.copyWith(color: C.mute)),
            const SizedBox(height: 22),
            PrimaryButton(label: 'Keep my seats', onTap: () => Navigator.of(ctx).pop(false)),
            const SizedBox(height: 10),
            Center(child: TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Release and go back', style: TextStyle(color: C.red, fontWeight: FontWeight.w600)))),
          ],
        ),
      ),
    );
    if (leave == true) {
      try {
        if (mounted) await SessionScope.read(context).api.cancel(_b.id);
      } catch (_) {}
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final m = _b.movie;
    final mm = _left.inMinutes.toString().padLeft(2, '0');
    final ss = (_left.inSeconds % 60).toString().padLeft(2, '0');
    final urgent = _left.inSeconds < 120;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop(false);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: C.bg,
          surfaceTintColor: Colors.transparent,
          title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w700)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () async {
              final nav = Navigator.of(context);
              if (await _confirmLeave()) nav.pop(false);
            },
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: (_expired || urgent ? C.red : C.accent).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: (_expired || urgent ? C.red : C.accent).withValues(alpha: 0.5)),
              ),
              child: Row(children: [
                Icon(_expired ? Icons.timer_off_rounded : Icons.timer_outlined, color: _expired || urgent ? C.red : C.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(_expired ? 'Your seat hold has expired.' : 'Seats are held for you. Complete payment in', style: T.body.copyWith(fontSize: 14)),
                ),
                if (!_expired) Text('$mm:$ss', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: urgent ? C.red : C.accent, fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.line)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (m != null) SizedBox(width: 84, child: Poster(movie: m, radius: 12, showTitle: false)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m?.title ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('${m?.ageRating ?? ''} · ${_b.format}', style: T.label),
                    const SizedBox(height: 12),
                    _line(Icons.theaters_rounded, '${_b.cinema} · ${_b.studio}'),
                    _line(Icons.event_rounded, fullDate(_b.startsAt)),
                    _line(Icons.schedule_rounded, hm(_b.startsAt)),
                    _line(Icons.event_seat_rounded, _b.seats),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 22),
            const Text('Payment method', style: T.h2),
            const SizedBox(height: 12),
            for (final p in payMethods) _methodTile(p),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.line)),
              child: Column(children: [
                _row('Tickets (${_b.seatCount})', rupiah(_b.subtotal)),
                _row('Service fee', rupiah(_b.serviceFee)),
                const Divider(color: C.line, height: 24),
                _row('Total', rupiah(_b.total), bold: true),
              ]),
            ),
            const SizedBox(height: 22),
            if (_expired)
              PrimaryButton(label: 'Choose seats again', onTap: () => Navigator.of(context).pop(false))
            else
              PrimaryButton(label: 'Pay now', trailing: rupiah(_b.total), loading: _paying, onTap: _pay),
            const SizedBox(height: 10),
            Center(child: Text('Demo payment: no money is charged.', style: T.label.copyWith(fontSize: 11))),
          ],
        ),
      ),
    );
  }

  Widget _line(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [Icon(i, size: 15, color: C.mute), const SizedBox(width: 8), Expanded(child: Text(t, style: const TextStyle(fontSize: 13.5)))]),
      );

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(a, style: bold ? const TextStyle(fontSize: 16, fontWeight: FontWeight.w800) : T.body.copyWith(color: C.mute)),
          const Spacer(),
          Text(b, style: TextStyle(fontSize: bold ? 20 : 15, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: bold ? C.accent : C.ink)),
        ]),
      );

  Widget _methodTile(PayMethod p) {
    final sel = _method == p.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        scale: 0.98,
        onTap: _expired ? null : () => setState(() => _method = p.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: sel ? C.accent.withValues(alpha: 0.08) : C.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: sel ? C.accent : C.line),
          ),
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: p.color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: Icon(p.icon, color: p.color, size: 21)),
            const SizedBox(width: 14),
            Expanded(child: Text(p.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sel ? C.accent : C.mute, width: sel ? 7 : 2)),
            ),
          ]),
        ),
      ),
    );
  }
}
