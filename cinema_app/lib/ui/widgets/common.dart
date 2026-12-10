import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../theme.dart';
import 'pressable.dart';

/// Poster: uses poster_url when the API provides one, otherwise draws a
/// typographic poster from the movie's colour so the app works without images.
class Poster extends StatelessWidget {
  const Poster({super.key, required this.movie, this.radius = 18, this.showTitle = true});
  final Movie movie;
  final double radius;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final url = movie.posterUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: url != null && url.isNotEmpty
            ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _Generated(movie: movie, showTitle: showTitle))
            : _Generated(movie: movie, showTitle: showTitle),
      ),
    );
  }
}

class _Generated extends StatelessWidget {
  const _Generated({required this.movie, required this.showTitle});
  final Movie movie;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final c = movie.color;
    final dark = HSLColor.fromColor(c).withLightness(0.12).toColor();
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      return Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c, dark]))),
          CustomPaint(painter: _PosterArt(seed: movie.id, color: c)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.75)], stops: const [0.45, 1]),
            ),
          ),
          if (showTitle)
            Positioned(
              left: w * 0.08,
              right: w * 0.08,
              bottom: w * 0.1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.genre.split(',').first.toUpperCase(), style: TextStyle(color: Colors.white70, fontSize: math.max(8, w * 0.05), letterSpacing: 2, fontWeight: FontWeight.w600)),
                  SizedBox(height: w * 0.025),
                  Text(movie.title, maxLines: 3, style: TextStyle(color: Colors.white, fontSize: math.max(12, w * 0.12), fontWeight: FontWeight.w800, height: 1.0, letterSpacing: -0.5)),
                ],
              ),
            ),
          Positioned(
            top: w * 0.06,
            right: w * 0.06,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: w * 0.04, vertical: w * 0.015),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(6)),
              child: Text(movie.ageRating, style: TextStyle(color: Colors.white, fontSize: math.max(8, w * 0.05), fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      );
    });
  }
}

class _PosterArt extends CustomPainter {
  _PosterArt({required this.seed, required this.color});
  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed * 97);
    final style = seed % 3;
    final light = HSLColor.fromColor(color).withLightness(0.75).toColor();
    if (style == 0) {
      // big sun / moon
      canvas.drawCircle(Offset(size.width * (0.3 + r.nextDouble() * 0.4), size.height * 0.32), size.width * 0.28, Paint()..color = light.withValues(alpha: 0.55));
      for (var i = 0; i < 5; i++) {
        final y = size.height * (0.5 + i * 0.05);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..strokeWidth = size.height * 0.012);
      }
    } else if (style == 1) {
      // mountains
      for (var layer = 0; layer < 3; layer++) {
        final path = Path()..moveTo(0, size.height);
        final base = size.height * (0.45 + layer * 0.1);
        for (var x = 0.0; x <= size.width; x += size.width / 6) {
          path.lineTo(x, base - r.nextDouble() * size.height * 0.15);
        }
        path
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.15 + layer * 0.12));
      }
    } else {
      // rings / orbit
      final c = Offset(size.width * 0.5, size.height * 0.36);
      for (var i = 1; i <= 6; i++) {
        canvas.drawCircle(c, size.width * 0.07 * i, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = light.withValues(alpha: 0.5 - i * 0.06));
      }
      canvas.drawCircle(c, size.width * 0.06, Paint()..color = light);
    }
  }

  @override
  bool shouldRepaint(covariant _PosterArt old) => old.seed != seed || old.color != color;
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onTap, this.loading = false, this.trailing});
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Pressable(
      onTap: enabled ? onTap : null,
      scale: 0.97,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: enabled ? C.accent : C.surfaceHi,
          borderRadius: BorderRadius.circular(18),
          boxShadow: enabled ? [BoxShadow(color: C.accent.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 8))] : null,
        ),
        child: loading
            ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: C.bg)))
            : Row(
                children: [
                  Expanded(child: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: enabled ? C.bg : C.mute))),
                  if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: enabled ? C.bg : C.mute)),
                  if (trailing == null) Icon(Icons.arrow_forward_rounded, color: enabled ? C.bg : C.mute),
                ],
              ),
      ),
    );
  }
}

class CircleBtn extends StatelessWidget {
  const CircleBtn({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.35), shape: BoxShape.circle, border: Border.all(color: C.line)),
          child: Icon(icon, size: 20, color: C.ink),
        ),
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 40, color: C.mute),
              const SizedBox(height: 14),
              Text(message, textAlign: TextAlign.center, style: T.body.copyWith(color: C.mute)),
              const SizedBox(height: 18),
              TextButton(onPressed: onRetry, child: const Text('Try again', style: TextStyle(color: C.accent, fontWeight: FontWeight.w700))),
            ],
          ),
        ),
      );
}

class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.width, required this.height, this.radius = 14});
  final double width;
  final double height;
  final double radius;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + _c.value * 3, 0),
              end: Alignment(-0.5 + _c.value * 3, 0),
              colors: const [C.surface, C.surfaceHi, C.surface],
            ),
          ),
        ),
      );
}
