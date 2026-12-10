import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import 'checkout_screen.dart';

class SeatScreen extends StatefulWidget {
  const SeatScreen({super.key, required this.showtimeId});
  final int showtimeId;

  @override
  State<SeatScreen> createState() => _SeatScreenState();
}

class _SeatScreenState extends State<SeatScreen> {
  SeatMap? _map;
  String? _error;
  bool _holding = false;
  final List<SeatInfo> _selected = [];
  final TransformationController _zoom = TransformationController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  Future<void> _load({bool keepSelection = false}) async {
    setState(() => _error = null);
    try {
      final m = await SessionScope.read(context).api.seatMap(widget.showtimeId);
      if (!mounted) return;
      setState(() {
        _map = m;
        final all = m.rows.expand((r) => r.seats).toList();
        if (keepSelection) {
          // drop anything that became taken meanwhile
          final ok = {for (final s in all) if (!s.isTaken) s.id: s};
          final kept = _selected.where((s) => ok.containsKey(s.id)).map((s) => ok[s.id]!).toList();
          _selected
            ..clear()
            ..addAll(kept);
        } else {
          _selected
            ..clear()
            ..addAll(all.where((s) => s.status == 'mine'));
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _toggle(SeatInfo s) {
    final m = _map!;
    if (s.isTaken) {
      HapticFeedback.heavyImpact();
      return;
    }
    final idx = _selected.indexWhere((e) => e.id == s.id);
    if (idx >= 0) {
      HapticFeedback.selectionClick();
      setState(() => _selected.removeAt(idx));
      return;
    }
    if (_selected.length >= m.maxSeats) {
      HapticFeedback.heavyImpact();
      toast(context, 'You can book up to ${m.maxSeats} seats at once.', error: true);
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _selected.add(s));
  }

  static int _bySeat(SeatInfo a, SeatInfo b) {
    final r = a.label.substring(0, 1).compareTo(b.label.substring(0, 1));
    if (r != 0) return r;
    return (int.tryParse(a.label.substring(1)) ?? 0).compareTo(int.tryParse(b.label.substring(1)) ?? 0);
  }

  int get _subtotal => _selected.fold(0, (t, s) => t + s.price);

  Future<void> _hold() async {
    final m = _map!;
    setState(() => _holding = true);
    try {
      final booking = await SessionScope.read(context).api.hold(m.id, _selected.map((s) => s.id).toList());
      if (!mounted) return;
      final done = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CheckoutScreen(booking: booking)));
      if (!mounted) return;
      if (done == true) {
        Navigator.of(context).pop();
      } else {
        _load(keepSelection: true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      toast(context, e.message, error: true);
      if (e.status == 409) _load(keepSelection: true);
    } finally {
      if (mounted) setState(() => _holding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _map;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.of(context).pop()),
        titleSpacing: 0,
        title: m == null
            ? const Text('Choose seats')
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.movie.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                Text('${m.cinema} · ${m.studio} · ${dayShort(m.startsAt)} ${m.startsAt.day} ${monthShort(m.startsAt)}, ${hm(m.startsAt)}', style: T.label),
              ]),
        actions: [IconButton(onPressed: () => _load(keepSelection: true), icon: const Icon(Icons.refresh_rounded))],
      ),
      body: m == null
          ? (_error != null ? ErrorView(message: _error!, onRetry: _load) : const Center(child: CircularProgressIndicator(color: C.accent)))
          : Column(
              children: [
                Expanded(child: _seatArea(m)),
                _legend(),
                _bottom(m),
              ],
            ),
    );
  }

  Widget _seatArea(SeatMap m) {
    return LayoutBuilder(builder: (context, box) {
      const labelW = 22.0;
      const gap = 4.0;
      final usable = box.maxWidth - 32 - labelW * 2;
      final cell = math.min(34.0, usable / m.cols);
      final seat = cell - gap;
      final gridW = cell * m.cols;
      return InteractiveViewer(
        transformationController: _zoom,
        minScale: 1,
        maxScale: 2.6,
        boundaryMargin: const EdgeInsets.all(80),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            children: [
              SizedBox(width: gridW + labelW * 2, height: 64, child: CustomPaint(painter: _ScreenPainter())),
              Text('SCREEN', style: T.caps.copyWith(fontSize: 10, letterSpacing: 6)),
              const SizedBox(height: 22),
              for (final row in m.rows)
                Padding(
                  padding: EdgeInsets.only(bottom: gap, top: row.seats.first.isSweetbox ? 14 : 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: labelW, child: Text(row.row, style: T.label.copyWith(fontSize: 11))),
                      SizedBox(
                        width: gridW,
                        height: seat,
                        child: Stack(children: [
                          for (final s in row.seats)
                            Positioned(left: s.col * cell + gap / 2, top: 0, width: seat, height: seat, child: _seat(s, seat)),
                        ]),
                      ),
                      SizedBox(width: labelW, child: Text(row.row, textAlign: TextAlign.right, style: T.label.copyWith(fontSize: 11))),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Text('Pinch to zoom', style: T.label.copyWith(fontSize: 11)),
            ],
          ),
            ),
          ),
        ),
      );
    });
  }

  Widget _seat(SeatInfo s, double size) {
    final sel = _selected.any((e) => e.id == s.id);
    Color fill;
    Color fg;
    if (s.isTaken) {
      fill = C.surfaceHi.withValues(alpha: 0.6);
      fg = C.mute.withValues(alpha: 0.4);
    } else if (sel) {
      fill = C.accent;
      fg = C.bg;
    } else if (s.isSweetbox) {
      fill = C.sweet.withValues(alpha: 0.18);
      fg = C.sweet;
    } else {
      fill = C.surfaceHi;
      fg = C.ink.withValues(alpha: 0.7);
    }
    return GestureDetector(
      onTap: () => _toggle(s),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        scale: sel ? 1.08 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(size * 0.32), topRight: Radius.circular(size * 0.32), bottomLeft: Radius.circular(size * 0.14), bottomRight: Radius.circular(size * 0.14)),
            border: Border.all(color: sel ? C.accent : (s.isSweetbox && !s.isTaken ? C.sweet.withValues(alpha: 0.5) : Colors.transparent)),
            boxShadow: sel ? [BoxShadow(color: C.accent.withValues(alpha: 0.45), blurRadius: 10)] : null,
          ),
          alignment: Alignment.center,
          child: s.isTaken
              ? Icon(Icons.close_rounded, size: size * 0.5, color: fg)
              : Text(s.label.substring(1), style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w700, color: fg)),
        ),
      ),
    );
  }

  Widget _legend() {
    Widget item(Color c, String t, {Color? border}) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 14, height: 14, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4), border: border == null ? null : Border.all(color: border))),
          const SizedBox(width: 6),
          Text(t, style: T.label.copyWith(fontSize: 11.5)),
        ]);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 8, children: [
        item(C.surfaceHi, 'Available'),
        item(C.accent, 'Selected'),
        item(C.surfaceHi.withValues(alpha: 0.6), 'Taken'),
        item(C.sweet.withValues(alpha: 0.18), 'Sweetbox', border: C.sweet),
      ]),
    );
  }

  Widget _bottom(SeatMap m) {
    final sorted = [..._selected]..sort(_bySeat);
    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.paddingOf(context).bottom + 14),
      decoration: const BoxDecoration(color: C.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(26)), border: Border(top: BorderSide(color: C.line))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('${_selected.length} seat${_selected.length == 1 ? '' : 's'}', style: T.label.copyWith(fontSize: 13)),
            const Spacer(),
            Text('Regular ${rupiah(m.price)} · Sweetbox ${rupiah(m.sweetboxPrice)}', style: T.label.copyWith(fontSize: 11)),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: sorted.isEmpty
                ? Align(alignment: Alignment.centerLeft, child: Text('Tap a seat to select it', style: T.body.copyWith(color: C.mute)))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) => GestureDetector(
                      onTap: () => _toggle(sorted[i]),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: C.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.accent.withValues(alpha: 0.5))),
                        child: Row(children: [
                          Text(sorted[i].label, style: const TextStyle(color: C.accent, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 4),
                          const Icon(Icons.close_rounded, size: 14, color: C.accent),
                        ]),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(label: 'Continue', trailing: _selected.isEmpty ? null : rupiah(_subtotal), loading: _holding, onTap: _selected.isEmpty ? null : _hold),
        ],
      ),
    );
  }
}

class _ScreenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.06, size.height * 0.75)
      ..quadraticBezierTo(size.width / 2, size.height * 0.05, size.width * 0.94, size.height * 0.75);
    // light spill
    final spill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      spill,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.accent.withValues(alpha: 0.18), C.accent.withValues(alpha: 0)]).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = C.accent.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = C.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
