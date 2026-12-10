import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/faux_qr.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key, required this.booking, this.fresh = false});
  final Booking booking;
  final bool fresh;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> with SingleTickerProviderStateMixin {
  late Booking _b = widget.booking;
  bool _cancelling = false;
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  bool get _canCancel => _b.isPaid && _b.startsAt.isAfter(DateTime.now().add(const Duration(hours: 2)));

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: const Text('Cancel this ticket?'),
        content: Text('Seats ${_b.seats} will be released. In this demo the refund is instant.', style: const TextStyle(color: C.mute)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Keep', style: TextStyle(color: C.ink))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Cancel ticket', style: TextStyle(color: C.red))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final s = SessionScope.read(context);
    setState(() => _cancelling = true);
    try {
      final b = await s.api.cancel(_b.id);
      s.ticketsChanged();
      if (!mounted) return;
      setState(() => _b = b);
      toast(context, 'Ticket cancelled.');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _b.movie;
    final cancelled = _b.status == 'cancelled' || _b.status == 'expired';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.fresh ? 'Payment successful' : 'E-ticket', style: const TextStyle(fontWeight: FontWeight.w700)),
        leading: IconButton(icon: Icon(widget.fresh ? Icons.close_rounded : Icons.arrow_back_rounded), onPressed: () => Navigator.of(context).pop()),
      ),
      body: AnimatedBuilder(
        animation: _in,
        builder: (context, child) {
          final t = Curves.easeOutBack.transform(_in.value.clamp(0.0, 1.0));
          return Opacity(opacity: _in.value.clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, 40 * (1 - t)), child: child));
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
          children: [
            if (widget.fresh)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Row(children: [
                  Container(width: 44, height: 44, decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: C.bg, size: 26)),
                  const SizedBox(width: 14),
                  const Expanded(child: Text("You're all set! Show this ticket at the entrance.", style: T.body)),
                ]),
              ),
            // ticket
            ClipPath(
              clipper: _TicketClipper(),
              child: Container(
                color: C.surface,
                child: Column(children: [
                  if (m != null)
                    Stack(children: [
                      SizedBox(height: 150, width: double.infinity, child: FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: 300, child: Poster(movie: m, radius: 0, showTitle: false)))),
                      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, C.surface])))),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 10,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                          Text('${m.ageRating} · ${_b.format} · ${m.durationText}', style: T.label),
                        ]),
                      ),
                    ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(children: [
                      Row(children: [_info('Date', '${dayShort(_b.startsAt)}, ${_b.startsAt.day} ${monthShort(_b.startsAt)}'), _info('Time', hm(_b.startsAt))]),
                      const SizedBox(height: 16),
                      Row(children: [_info('Cinema', _b.cinema), _info('Studio', _b.studio)]),
                      const SizedBox(height: 16),
                      Row(children: [_info('Seats', _b.seats), _info('Total', rupiah(_b.total))]),
                    ]),
                  ),
                  // perforation
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: LayoutBuilder(builder: (context, box) {
                      final n = (box.maxWidth / 12).floor();
                      return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(n, (_) => Container(width: 6, height: 2, color: C.line)));
                    }),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
                    child: Column(children: [
                      Stack(alignment: Alignment.center, children: [
                        Opacity(opacity: cancelled ? 0.15 : 1, child: FauxQr(data: _b.code, size: 170)),
                        if (cancelled)
                          Transform.rotate(
                            angle: -0.2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(border: Border.all(color: C.red, width: 2), borderRadius: BorderRadius.circular(8)),
                              child: Text(_b.status.toUpperCase(), style: const TextStyle(color: C.red, fontWeight: FontWeight.w900, letterSpacing: 3, fontSize: 20)),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: _b.code));
                          toast(context, 'Booking code copied.');
                        },
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(_b.code, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 3)),
                          const SizedBox(width: 8),
                          const Icon(Icons.copy_rounded, size: 16, color: C.mute),
                        ]),
                      ),
                      const SizedBox(height: 4),
                      Text('Booking code', style: T.label.copyWith(fontSize: 11)),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            Text(_b.cinemaAddress, textAlign: TextAlign.center, style: T.label),
            const SizedBox(height: 24),
            if (widget.fresh) PrimaryButton(label: 'Done', onTap: () => Navigator.of(context).pop()),
            if (!widget.fresh && _canCancel)
              Center(
                child: TextButton.icon(
                  onPressed: _cancelling ? null : _cancel,
                  icon: _cancelling ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: C.red)) : const Icon(Icons.cancel_outlined, color: C.red),
                  label: const Text('Cancel ticket', style: TextStyle(color: C.red, fontWeight: FontWeight.w600)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _info(String k, String v) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k.toUpperCase(), style: T.caps.copyWith(fontSize: 10)),
          const SizedBox(height: 4),
          Text(v, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Ticket outline with rounded corners and two half-circle notches at the perforation.
class _TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const r = 22.0;
    const notch = 14.0;
    final notchY = size.height - 290; // lines up with the perforation above the QR section
    final p = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(r)));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(size.width, notchY), radius: notch));
    return Path.combine(PathOperation.difference, p, holes);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
