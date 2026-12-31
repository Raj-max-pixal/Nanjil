import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../tamil_labels.dart';
import '../theme.dart';

/// Gen-Z "Insta" design tokens and motion primitives for Naanjil.
///
/// Everything here is presentation only. Animations respect the platform
/// "reduce motion" setting (MediaQuery.disableAnimations).

const genZViolet = Color(0xFF7C3AED);
const genZPink = Color(0xFFFF4D8D);
const genZOrange = Color(0xFFFFA85C);
const genZAqua = Color(0xFF22D3EE);
const genZYellow = Color(0xFFF9CE34);

/// Instagram-style gradient, violet to pink to orange.
const genZGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [genZViolet, genZPink, genZOrange],
);

bool _reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// Slowly drifting colour blobs behind the whole app. Cheap radial gradients,
/// no per-frame blur.
class AnimatedMeshBackdrop extends StatefulWidget {
  final Widget child;
  const AnimatedMeshBackdrop({super.key, required this.child});
  @override
  State<AnimatedMeshBackdrop> createState() => _AnimatedMeshBackdropState();
}

class _AnimatedMeshBackdropState extends State<AnimatedMeshBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 24));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_reduceMotion(context)) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // The soft colours behind the pages fade right down in the other themes.
  Color _glow(Color c) => skin.value.classic ? c : skin.value.primary.withValues(alpha: c.a * .25);

  Widget _blob(Alignment a, Color color, double radius) => Align(
        alignment: a,
        child: IgnorePointer(
          child: Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                  colors: [color, color.withValues(alpha: 0)],
                  stops: const [0, 1]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: skin.value.bg,
        child: Stack(fit: StackFit.expand, children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = _c.value * 2 * math.pi;
              return Stack(fit: StackFit.expand, children: [
                _blob(Alignment(-.9 + .25 * math.sin(t), -.8 + .2 * math.cos(t)),
                    _glow(const Color(0x66A78BFA)), 260),
                _blob(Alignment(.95 + .12 * math.cos(t), -.3 + .3 * math.sin(t)),
                    _glow(const Color(0x55FF8FB8)), 240),
                _blob(Alignment(.2 + .3 * math.sin(t + 2), .95),
                    _glow(const Color(0x4D67E8F9)), 280),
                _blob(Alignment(-.7 + .2 * math.cos(t + 1), .6),
                    _glow(const Color(0x40FFC48A)), 220),
              ]);
            },
          ),
          widget.child,
        ]),
      );
}

/// Gives a card real depth: it tilts toward the pointer / finger in 3D and
/// lifts slightly while pressed. Purely visual; taps pass through unchanged.
class Tilt3D extends StatefulWidget {
  final Widget child;
  final double maxTilt;
  final double radius;
  const Tilt3D({
    super.key,
    required this.child,
    this.maxTilt = .16,
    this.radius = 20,
  });
  @override
  State<Tilt3D> createState() => _Tilt3DState();
}

class _Tilt3DState extends State<Tilt3D> {
  Offset _tilt = Offset.zero; // -1..1 on each axis
  bool _down = false;

  void _update(Offset local, Size size) {
    if (size.isEmpty) return;
    final dx = (local.dx / size.width * 2 - 1).clamp(-1.0, 1.0);
    final dy = (local.dy / size.height * 2 - 1).clamp(-1.0, 1.0);
    setState(() => _tilt = Offset(dx, dy));
  }

  void _reset() => setState(() {
        _tilt = Offset.zero;
        _down = false;
      });

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return widget.child;
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth.isFinite ? box.maxWidth : 0,
          box.maxHeight.isFinite ? box.maxHeight : 0);
      return MouseRegion(
        onHover: (e) => _update(e.localPosition, size),
        onExit: (_) => _reset(),
        child: Listener(
          onPointerDown: (e) {
            _down = true;
            _update(e.localPosition, size);
          },
          onPointerMove: (e) => _update(e.localPosition, size),
          onPointerUp: (_) => _reset(),
          onPointerCancel: (_) => _reset(),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(begin: Offset.zero, end: _tilt),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            builder: (_, t, child) {
              final m = Matrix4.identity()
                ..setEntry(3, 2, .0012)
                ..rotateX(-t.dy * widget.maxTilt)
                ..rotateY(t.dx * widget.maxTilt)
                ..scale(_down ? .985 : 1.0);
              return Transform(
                alignment: Alignment.center,
                transform: m,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.radius),
                    // Soft moving highlight that sells the 3D surface.
                    gradient: LinearGradient(
                      begin: Alignment(-t.dx - .6, -t.dy - .6),
                      end: Alignment(-t.dx + .6, -t.dy + .6),
                      colors: [
                        Colors.white.withValues(alpha: .10 * t.distance),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: child,
                ),
              );
            },
            child: widget.child,
          ),
        ),
      );
    });
  }
}

/// Instagram story ring: a gradient sweep that slowly rotates.
class StoryRing extends StatefulWidget {
  final double size;
  final bool active;
  final Widget child;
  const StoryRing({
    super.key,
    required this.child,
    this.size = 62,
    this.active = true,
  });
  @override
  State<StoryRing> createState() => _StoryRingState();
}

class _StoryRingState extends State<StoryRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 5));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.active && !_reduceMotion(context)) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: widget.active
                    ? SweepGradient(
                        transform: GradientRotation(_c.value * 2 * math.pi),
                        colors: const [
                          genZYellow,
                          genZPink,
                          genZViolet,
                          genZAqua,
                          genZYellow,
                        ],
                      )
                    : null,
                color: widget.active ? null : const Color(0xFFD9D4E4),
              ),
            ),
          ),
          Container(
            width: widget.size - 6,
            height: widget.size - 6,
            padding: const EdgeInsets.all(2.5),
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: paint(Colors.white)),
            child: ClipOval(child: widget.child),
          ),
        ]),
      );
}

/// Fade and rise into place when first built. Pass [index] to stagger lists.
class Reveal extends StatelessWidget {
  final Widget child;
  final int index;
  const Reveal({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + 60 * math.min(index, 8)),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c),
      ),
      child: child,
    );
  }
}

/// One destination in [FloatingPillNav].
class PillNavItem {
  final IconData icon;
  final String label;
  const PillNavItem(this.icon, this.label);
}

/// Floating pill-shaped bottom navigation with a sliding gradient indicator.
/// The item at [createIndex] is a raised gradient action button.
class FloatingPillNav extends StatelessWidget {
  final List<PillNavItem> items;
  final int index;
  final int createIndex;
  final bool dark;
  final ValueChanged<int> onTap;
  const FloatingPillNav({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
    this.createIndex = -1,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white70 : fore(const Color(0xFF6B6480));
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: dark
                ? const Color(0xE61A1425)
                : paint(Colors.white.withValues(alpha: .92)),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
                color: dark ? Colors.white12 : paint(Color(0xFFEDE7FA))),
            boxShadow: [
              BoxShadow(
                  color: genZViolet.withValues(alpha: dark ? .35 : .18),
                  blurRadius: 30,
                  offset: const Offset(0, 12)),
            ],
          ),
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: i == createIndex
                    ? _CreateButton(item: items[i], onTap: () => onTap(i))
                    : _NavButton(
                        item: items[i],
                        selected: i == index,
                        color: fg,
                        onTap: () => onTap(i)),
              ),
          ]),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final PillNavItem item;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _NavButton({
    required this.item,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final d = _reduceMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    return Semantics(
      button: true,
      selected: selected,
      label: tx(item.label),
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: Center(
          child: AnimatedContainer(
            duration: d,
            curve: Curves.easeOutCubic,
            width: selected ? 46 : 40,
            height: selected ? 46 : 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: selected ? genZGradient : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                          color: genZPink.withValues(alpha: .45),
                          blurRadius: 14,
                          offset: const Offset(0, 6))
                    ]
                  : null,
            ),
            child: Icon(item.icon,
                size: selected ? 23 : 22,
                color: selected ? Colors.white : color),
          ),
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  final PillNavItem item;
  final VoidCallback onTap;
  const _CreateButton({required this.item, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tx(item.label),
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                gradient: const LinearGradient(
                    colors: [genZViolet, genZPink],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                boxShadow: [
                  BoxShadow(
                      color: genZViolet.withValues(alpha: .5),
                      blurRadius: 16,
                      offset: const Offset(0, 7)),
                ],
              ),
              child: Icon(item.icon, color: Colors.white, size: 26),
            ),
          ),
        ),
      );
}
