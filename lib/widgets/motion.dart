import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

// Small shared motion, kept quiet because these run many times a day:
// ease-out entrances of about 220 ms, a 0.97 press, no bounce.
// Everything turns off when the phone asks for reduced motion.

bool _reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Shrinks its child a little while a finger is down, like a real button.
/// It only listens to the pointer, so the child's own tap handling still works.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});
  final Widget child;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool down) { if (down != _down) setState(() => _down = down); }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && !_reduced(context) ? 0.97 : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// Fades and slides a list item up into place the first time it is built.
/// [index] staggers rows by 30 ms each (capped, so long lists don't wait).
class EnterUp extends StatefulWidget {
  const EnterUp({super.key, required this.index, required this.child});
  final int index;
  final Widget child;
  @override
  State<EnterUp> createState() => _EnterUpState();
}

class _EnterUpState extends State<EnterUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Curves.easeOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status != AnimationStatus.dismissed) return;
    if (_reduced(context)) {
      _c.value = 1;
      return;
    }
    Future.delayed(Duration(milliseconds: 30 * widget.index.clamp(0, 8)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    builder: (context, child) => Opacity(
      opacity: _t.value,
      child: Transform.translate(offset: Offset(0, 12 * (1 - _t.value)), child: child),
    ),
    child: widget.child,
  );
}

/// A soft light sweeping across a loading placeholder.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) {
          final x = -1.5 + 3 * _c.value;
          return LinearGradient(
            begin: Alignment(x - 0.6, 0),
            end: Alignment(x + 0.6, 0),
            colors: [Colors.transparent, AppColors.surface.withValues(alpha: 0.55), Colors.transparent],
          ).createShader(rect);
        },
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Double tap the child (a post photo) to like it: a big heart pops up and fades.
class DoubleTapHeart extends StatefulWidget {
  const DoubleTapHeart({super.key, required this.onDoubleTap, required this.child});
  final VoidCallback onDoubleTap;
  final Widget child;
  @override
  State<DoubleTapHeart> createState() => _DoubleTapHeartState();
}

class _DoubleTapHeartState extends State<DoubleTapHeart> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTap: () {
      widget.onDoubleTap();
      if (!_reduced(context)) _c.forward(from: 0);
    },
    child: Stack(alignment: Alignment.center, children: [
      widget.child,
      IgnorePointer(child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          if (t == 0 || t == 1) return const SizedBox.shrink();
          // Grows in fast (first 30%), holds, then fades out
          final scale = Curves.easeOutBack.transform((t / 0.3).clamp(0, 1)) * 1.0;
          final opacity = t < 0.6 ? 1.0 : 1 - (t - 0.6) / 0.4;
          return Opacity(opacity: opacity, child: Transform.scale(scale: scale,
            child: const Icon(Icons.favorite, size: 96, color: Colors.white,
              shadows: [Shadow(blurRadius: 18, color: Color(0x55000000))])));
        },
      )),
    ]),
  );
}
