import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/pressable.dart';
import 'seat_screen.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key, required this.movie});
  final Movie movie;

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late DateTime _date;
  ShowtimeDay? _day;
  bool _loading = false;
  String? _error;
  ShowtimeSlot? _picked;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
    if (!widget.movie.comingSoon) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _picked = null;
    });
    try {
      final d = await SessionScope.read(context).api.showtimes(widget.movie.id, _date);
      if (mounted) setState(() => _day = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pickDate(DateTime d) {
    if (d == _date) return;
    HapticFeedback.selectionClick();
    _date = d;
    _load();
  }

  Future<void> _continue() async {
    final slot = _picked;
    if (slot == null) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SeatScreen(showtimeId: slot.id)));
    if (mounted) _load(); // availability may have changed
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.movie;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header(m, width)),
              SliverToBoxAdapter(child: _info(m)),
              if (m.comingSoon) SliverToBoxAdapter(child: _comingSoon(m)) else ..._schedule(),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
          Positioned(top: MediaQuery.paddingOf(context).top + 8, left: 16, child: CircleBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop())),
          if (!m.comingSoon)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                offset: _picked == null ? const Offset(0, 1.2) : Offset.zero,
                child: Container(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.paddingOf(context).bottom + 14),
                  decoration: const BoxDecoration(color: C.surface, border: Border(top: BorderSide(color: C.line))),
                  child: PrimaryButton(
                    label: _picked == null ? 'Choose seats' : 'Choose seats · ${_picked!.time}',
                    trailing: _picked == null ? null : rupiah(_picked!.price),
                    onTap: _continue,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(Movie m, double width) {
    return SizedBox(
      height: width * 1.05,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // blurred backdrop
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Transform.scale(scale: 1.3, child: Poster(movie: m, radius: 0, showTitle: false)),
          ),
          DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.2), C.bg]))),
          Align(
            alignment: const Alignment(0, 0.35),
            child: Container(
              width: width * 0.5,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: m.color.withValues(alpha: 0.5), blurRadius: 50, offset: const Offset(0, 20))]),
              child: Hero(tag: 'poster-${m.id}', child: Poster(movie: m, radius: 20)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(Movie m) {
    Widget chip(IconData i, String t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(100), border: Border.all(color: C.line)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 16, color: C.accent), const SizedBox(width: 6), Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.title, style: T.h1),
          const SizedBox(height: 6),
          Text(m.genre, style: T.label.copyWith(fontSize: 14)),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (m.rating > 0) chip(Icons.star_rounded, m.rating.toStringAsFixed(1)),
            chip(Icons.schedule_rounded, m.durationText),
            chip(Icons.verified_user_outlined, m.ageRating),
            chip(Icons.translate_rounded, m.language),
          ]),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.synopsis, maxLines: _expanded ? null : 3, overflow: _expanded ? null : TextOverflow.ellipsis, style: T.body.copyWith(color: C.ink.withValues(alpha: 0.85))),
                  const SizedBox(height: 6),
                  Text(_expanded ? 'Show less' : 'Read more', style: const TextStyle(color: C.accent, fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _kv('Director', m.director),
          _kv('Cast', m.cast),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 80, child: Text(k, style: T.label.copyWith(fontSize: 13))),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 13.5))),
        ]),
      );

  Widget _comingSoon(Movie m) {
    final d = m.releaseDate;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: C.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: C.accent.withValues(alpha: 0.4))),
        child: Row(children: [
          const Icon(Icons.event_rounded, color: C.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Text(d == null ? 'Tickets go on sale soon.' : 'In cinemas from ${fullDate(d)}. Tickets go on sale one week before.', style: T.body),
          ),
        ]),
      ),
    );
  }

  List<Widget> _schedule() {
    final today = DateTime.now();
    final days = List.generate(7, (i) => DateTime(today.year, today.month, today.day + i));
    final avail = _day?.availableDates.map((d) => DateTime(d.year, d.month, d.day)).toSet();
    return [
      const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(22, 28, 22, 14), child: Text('Schedule', style: T.h2))),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final d = days[i];
              final sel = d == _date;
              final has = avail == null || avail.contains(d);
              return Pressable(
                onTap: has ? () => _pickDate(d) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 62,
                  decoration: BoxDecoration(
                    color: sel ? C.accent : C.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: sel ? C.accent : C.line),
                  ),
                  child: Opacity(
                    opacity: has ? 1 : 0.35,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(i == 0 ? 'Today' : dayShort(d), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sel ? C.bg : C.mute)),
                      const SizedBox(height: 4),
                      Text('${d.day}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: sel ? C.bg : C.ink)),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      if (_loading && _day == null)
        const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: C.accent))))
      else if (_error != null)
        SliverToBoxAdapter(child: ErrorView(message: _error!, onRetry: _load))
      else if (_day != null && _day!.cinemas.isEmpty)
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(40), child: Text('No shows on this date.', textAlign: TextAlign.center, style: T.body.copyWith(color: C.mute))))
      else if (_day != null)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, i) => AnimatedOpacity(duration: const Duration(milliseconds: 200), opacity: _loading ? 0.4 : 1, child: _cinema(_day!.cinemas[i])), childCount: _day!.cinemas.length),
          ),
        ),
    ];
  }

  Widget _cinema(CinemaShowtimes c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.theaters_rounded, size: 18, color: C.accent),
            const SizedBox(width: 8),
            Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          ]),
          const SizedBox(height: 4),
          Text(c.address, style: T.label),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [for (final s in c.slots) _slot(s)]),
        ],
      ),
    );
  }

  Widget _slot(ShowtimeSlot s) {
    final sel = _picked?.id == s.id;
    final disabled = s.isPast || s.available == 0;
    final fillColor = s.fill > 0.8 ? C.red : (s.fill > 0.5 ? C.accent : C.green);
    return Pressable(
      onTap: disabled
          ? null
          : () {
              HapticFeedback.selectionClick();
              setState(() => _picked = sel ? null : s);
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 92,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        decoration: BoxDecoration(
          color: sel ? C.accent : C.surfaceHi,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? C.accent : C.line),
        ),
        child: Opacity(
          opacity: disabled ? 0.35 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.time, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: sel ? C.bg : C.ink)),
              const SizedBox(height: 2),
              Text('${s.format} · ${s.studio}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: sel ? C.bg.withValues(alpha: 0.7) : C.mute)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(value: s.fill, minHeight: 3, backgroundColor: (sel ? C.bg : C.ink).withValues(alpha: 0.12), valueColor: AlwaysStoppedAnimation(sel ? C.bg : fillColor)),
              ),
              const SizedBox(height: 4),
              Text(s.isPast ? 'Started' : (s.available == 0 ? 'Sold out' : '${s.available} left'), style: TextStyle(fontSize: 10, color: sel ? C.bg.withValues(alpha: 0.8) : C.mute)),
            ],
          ),
        ),
      ),
    );
  }
}
