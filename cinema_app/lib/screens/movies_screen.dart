import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api.dart';
import '../models/models.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import '../ui/widgets/pressable.dart';
import 'movie_detail_screen.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final PageController _page = PageController(viewportFraction: 0.68);
  final _search = TextEditingController();
  Timer? _debounce;
  List<Movie>? _now;
  List<Movie>? _soon;
  List<Movie>? _results;
  String? _error;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _page.dispose();
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final api = SessionScope.read(context).api;
    setState(() => _error = null);
    try {
      final r = await Future.wait([api.movies(status: 'now_showing'), api.movies(status: 'coming_soon')]);
      if (!mounted) return;
      setState(() {
        _now = r[0];
        _soon = r[1];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    if (q.trim().isEmpty) {
      setState(() => _results = null);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final r = await SessionScope.read(context).api.movies(query: q.trim());
        if (mounted) setState(() => _results = r);
      } on ApiException catch (e) {
        if (mounted) toast(context, e.message, error: true);
      }
    });
  }

  void _open(Movie m) {
    Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 550),
      reverseTransitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: MovieDetailScreen(movie: m)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final user = SessionScope.of(context).user;
    if (_error != null && _now == null) return ErrorView(message: _error!, onRetry: _load);
    final bg = (_now != null && _now!.isNotEmpty) ? _now![_current.clamp(0, _now!.length - 1)].color : C.bg;
    return Stack(
      children: [
        // ambient colour of the focused poster
        AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          height: 520,
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bg.withValues(alpha: 0.45), C.bg])),
        ),
        RefreshIndicator(
          color: C.accent,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Hi, ${user?.name.split(' ').first ?? 'there'} 👋', style: T.label.copyWith(fontSize: 14)),
                                  const SizedBox(height: 4),
                                  const Text('What are we watching?', style: T.h2),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(color: C.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(100), border: Border.all(color: C.line)),
                              child: const Row(children: [Icon(Icons.location_on_rounded, size: 16, color: C.accent), SizedBox(width: 4), Text('Yogyakarta', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))]),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _search,
                          onChanged: _onSearch,
                          style: const TextStyle(color: C.ink),
                          decoration: InputDecoration(
                            hintText: 'Search movies or genres',
                            prefixIcon: const Icon(Icons.search_rounded, color: C.mute),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.close_rounded, color: C.mute),
                                    onPressed: () {
                                      _search.clear();
                                      _onSearch('');
                                      FocusScope.of(context).unfocus();
                                    }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_results != null) ..._searchSlivers() else ..._homeSlivers(),
              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _searchSlivers() {
    final r = _results!;
    if (r.isEmpty) {
      return [
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(40), child: Text('No movies found.', textAlign: TextAlign.center, style: T.body.copyWith(color: C.mute)))),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 18, crossAxisSpacing: 14, childAspectRatio: 0.56),
          delegate: SliverChildBuilderDelegate((context, i) => _gridCard(r[i]), childCount: r.length),
        ),
      ),
    ];
  }

  List<Widget> _homeSlivers() {
    final now = _now;
    final width = MediaQuery.sizeOf(context).width;
    final posterW = width * 0.62;
    return [
      const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(22, 26, 22, 14), child: Text('Now showing', style: T.h2))),
      SliverToBoxAdapter(
        child: SizedBox(
          height: posterW * 1.5 + 20,
          child: now == null
              ? Center(child: Shimmer(width: posterW, height: posterW * 1.5, radius: 22))
              : PageView.builder(
                  controller: _page,
                  itemCount: now.length,
                  onPageChanged: (i) {
                    HapticFeedback.selectionClick();
                    setState(() => _current = i);
                  },
                  itemBuilder: (context, i) => AnimatedBuilder(
                    animation: _page,
                    builder: (context, child) {
                      double off = (_current - i).toDouble();
                      if (_page.hasClients && _page.position.haveDimensions) off = (_page.page ?? 0.0) - i;
                      final a = off.clamp(-1.0, 1.0);
                      final m = Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(a * 0.35);
                      return Transform(
                        alignment: Alignment.center,
                        transform: m,
                        child: Transform.scale(scale: 1 - a.abs() * 0.14, child: Opacity(opacity: 1 - a.abs() * 0.4, child: child)),
                      );
                    },
                    child: Pressable(
                      scale: 0.97,
                      onTap: () => _open(now[i]),
                      child: Center(
                        child: Container(
                          width: posterW,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: now[i].color.withValues(alpha: 0.45), blurRadius: 40, offset: const Offset(0, 18))]),
                          child: Hero(tag: 'poster-${now[i].id}', child: Poster(movie: now[i], radius: 22)),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
      if (now != null && now.isNotEmpty)
        SliverToBoxAdapter(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Padding(
              key: ValueKey(_current),
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Column(
                children: [
                  Text(now[_current].title, textAlign: TextAlign.center, style: T.h2.copyWith(fontSize: 22)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star_rounded, color: C.accent, size: 18),
                      const SizedBox(width: 4),
                      Text(now[_current].rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('  ·  ${now[_current].genre}  ·  ${now[_current].durationText}', style: T.label.copyWith(fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(22, 34, 22, 14), child: Text('Coming soon', style: T.h2))),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 250,
          child: _soon == null
              ? ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 22), children: const [Shimmer(width: 130, height: 195), SizedBox(width: 14), Shimmer(width: 130, height: 195)])
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  itemCount: _soon!.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => SizedBox(width: 130, child: _smallCard(_soon![i])),
                ),
        ),
      ),
    ];
  }

  Widget _smallCard(Movie m) {
    final d = m.releaseDate;
    return Pressable(
      scale: 0.96,
      onTap: () => _open(m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(tag: 'poster-${m.id}', child: Poster(movie: m, radius: 16)),
          const SizedBox(height: 10),
          Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(d == null ? 'Soon' : '${d.day} ${monthShort(d)}', style: T.label.copyWith(color: C.accent)),
        ],
      ),
    );
  }

  Widget _gridCard(Movie m) {
    return Pressable(
      scale: 0.96,
      onTap: () => _open(m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(tag: 'poster-${m.id}', child: Poster(movie: m)),
          const SizedBox(height: 10),
          Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(m.comingSoon ? 'Coming soon' : '★ ${m.rating.toStringAsFixed(1)} · ${m.genre.split(',').first}', style: T.label),
        ],
      ),
    );
  }
}

