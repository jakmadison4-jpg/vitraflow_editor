// VitraFlow Studio — Phase 1 starter build (single file)
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));
  runApp(const VitraFlowApp());
}

// ===========================================================================
// THEME
// ===========================================================================

class VColors {
  VColors._();
  static const primary = Color(0xFF8657FF);
  static const secondary = Color(0xFF5425CE);
  static const accent = Color(0xFFB89AFF);
  static const background = Color(0xFF090912);
  static const surface = Color(0xFF171728);
  static const text = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFAAAABD);
  static const danger = Color(0xFFFF5C7A);
}

ThemeData buildVitraTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: VColors.background,
    splashFactory: NoSplash.splashFactory,
    colorScheme: base.colorScheme.copyWith(
      primary: VColors.primary,
      secondary: VColors.secondary,
      surface: VColors.surface,
      error: VColors.danger,
    ),
    textTheme:
        base.textTheme.apply(bodyColor: VColors.text, displayColor: VColors.text),
  );
}

class VitraFlowApp extends StatelessWidget {
  const VitraFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VitraFlow Studio',
      debugShowCheckedModeBanner: false,
      theme: buildVitraTheme(),
      home: const AppShell(),
    );
  }
}

// ===========================================================================
// LIQUID GLASS — CORE PRIMITIVES
// ===========================================================================

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 24,
    this.blur = 20,
    this.tint = VColors.primary,
    this.fillAlpha = 0.12,
    this.padding,
    this.glow = false,
    this.pressed = false,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color tint;
  final double fillAlpha;
  final EdgeInsetsGeometry? padding;
  final bool glow;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final opaque = MediaQuery.of(context).highContrast;
    final br = BorderRadius.circular(radius);
    final a = pressed ? fillAlpha + 0.08 : fillAlpha;

    final fill = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: opaque
              ? const [VColors.surface, VColors.surface]
              : [
                  Colors.white.withValues(alpha: a + 0.06),
                  tint.withValues(alpha: a * 0.7),
                ],
        ),
      ),
      child: child,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: pressed ? 12 : 24,
            offset: Offset(0, pressed ? 6 : 12),
          ),
          if (glow)
            BoxShadow(
              color: tint.withValues(alpha: 0.40),
              blurRadius: 28,
              spreadRadius: -4,
            ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius),
        child: ClipRRect(
          borderRadius: br,
          child: opaque
              ? fill
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: fill,
                ),
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr =
        RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius));

    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.5),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.16), Colors.transparent],
        ).createShader(rect),
    );
    canvas.restore();

    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.60),
            Colors.white.withValues(alpha: 0.06),
            VColors.accent.withValues(alpha: 0.35),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
}

/// Shared press behaviour: pressed state, disabled state, haptics,
/// semantics and a minimum 48x48 touch target.
class GlassPressable extends StatefulWidget {
  const GlassPressable({
    super.key,
    required this.builder,
    required this.onTap,
    this.enabled = true,
    this.semanticLabel,
    this.selected,
    this.toggled,
    this.haptic = true,
    this.minSize = const Size(48, 48),
  });

  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final bool enabled;
  final String? semanticLabel;
  final bool? selected;
  final bool? toggled;
  final bool haptic;
  final Size minSize;

  @override
  State<GlassPressable> createState() => _GlassPressableState();
}

class _GlassPressableState extends State<GlassPressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      button: true,
      enabled: active,
      selected: widget.selected,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: active ? (_) => _set(true) : null,
        onTapUp: active ? (_) => _set(false) : null,
        onTapCancel: active ? () => _set(false) : null,
        onTap: active
            ? () {
                if (widget.haptic) HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minSize.width,
            minHeight: widget.minSize.height,
          ),
          child: AnimatedScale(
            scale: _down ? 0.96 : 1,
            duration:
                reduceMotion ? Duration.zero : const Duration(milliseconds: 90),
            child: Opacity(
              opacity: active ? 1 : 0.4,
              child: widget.builder(context, _down),
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// BUTTONS, CARDS, PANELS
// ===========================================================================

enum GlassButtonVariant { primary, secondary }

class LiquidGlassButton extends StatelessWidget {
  const LiquidGlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = GlassButtonVariant.secondary,
    this.selected = false,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GlassButtonVariant variant;
  final bool selected;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final primary = variant == GlassButtonVariant.primary;
    return GlassPressable(
      enabled: !loading,
      onTap: onPressed,
      selected: selected,
      semanticLabel: loading ? '$label, loading' : label,
      builder: (context, pressed) => GlassSurface(
        radius: 20,
        blur: 16,
        tint: primary ? VColors.primary : VColors.accent,
        fillAlpha: primary ? 0.38 : (selected ? 0.26 : 0.10),
        glow: primary || selected,
        pressed: pressed,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            else if (icon != null)
              Icon(icon,
                  size: 20, color: selected ? VColors.accent : Colors.white),
            if (loading || icon != null) const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.selected = false,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget surface(bool pressed) => GlassSurface(
          radius: radius,
          glow: selected,
          pressed: pressed,
          tint: selected ? VColors.primary : VColors.accent,
          fillAlpha: selected ? 0.22 : 0.10,
          padding: padding,
          child: child,
        );
    if (onTap == null) return surface(false);
    return GlassPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: semanticLabel,
      builder: (_, pressed) => surface(pressed),
    );
  }
}

class LiquidGlassPanel extends StatelessWidget {
  const LiquidGlassPanel(
      {super.key, required this.child, this.title, this.trailing});

  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: 28,
      blur: 30,
      fillAlpha: 0.09,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                ),
                if (trailing != null) trailing!,
              ]),
            ),
          child,
        ],
      ),
    );
  }
}

// ===========================================================================
// CONTROLS: TOGGLE, SLIDER, TAB BAR, TOOLBAR
// ===========================================================================

class LiquidGlassToggle extends StatelessWidget {
  const LiquidGlassToggle(
      {super.key,
      required this.value,
      required this.onChanged,
      required this.label});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GlassPressable(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      toggled: value,
      semanticLabel: label,
      minSize: const Size(56, 48),
      builder: (_, pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 56,
        height: 32,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
              colors: value
                  ? const [VColors.primary, VColors.secondary]
                  : [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.06),
                    ]),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          boxShadow: value
              ? [
                  BoxShadow(
                      color: VColors.primary.withValues(alpha: 0.5),
                      blurRadius: 14,
                      spreadRadius: -3)
                ]
              : null,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: pressed ? 30 : 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white, Color(0xFFD9CCFF)]),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2))
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LiquidGlassSlider extends StatelessWidget {
  const LiquidGlassSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });

  final double value, min, max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 6,
        activeTrackColor: VColors.primary,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
        thumbColor: Colors.white,
        overlayColor: VColors.primary.withValues(alpha: 0.2),
        thumbShape:
            const RoundSliderThumbShape(enabledThumbRadius: 11, elevation: 6),
      ),
      child: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      ),
    );
  }
}

class LiquidGlassTabBar extends StatelessWidget {
  const LiquidGlassTabBar(
      {super.key,
      required this.tabs,
      required this.selectedIndex,
      required this.onChanged})
      : assert(tabs.length > 1);

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final n = tabs.length;
    return GlassSurface(
      radius: 18,
      blur: 18,
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: 44,
        child: Stack(children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment(-1 + 2 * selectedIndex / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                      colors: [VColors.primary, VColors.secondary]),
                  boxShadow: [
                    BoxShadow(
                        color: VColors.primary.withValues(alpha: 0.5),
                        blurRadius: 14,
                        spreadRadius: -4)
                  ],
                ),
              ),
            ),
          ),
          Row(children: [
            for (var i = 0; i < n; i++)
              Expanded(
                child: GlassPressable(
                  onTap: () => onChanged(i),
                  selected: i == selectedIndex,
                  semanticLabel: tabs[i],
                  builder: (_, __) => Center(
                    child: Text(tabs[i],
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: i == selectedIndex
                              ? Colors.white
                              : VColors.textSecondary,
                        )),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

class ToolbarAction {
  const ToolbarAction(
      {required this.icon,
      required this.label,
      required this.onPressed,
      this.selected = false});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
}

class LiquidGlassToolbar extends StatelessWidget {
  const LiquidGlassToolbar({super.key, required this.actions});
  final List<ToolbarAction> actions;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: 22,
      blur: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final a in actions)
            GlassPressable(
              onTap: a.onPressed,
              selected: a.selected,
              semanticLabel: a.label,
              minSize: const Size(64, 56),
              builder: (_, pressed) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: a.selected
                      ? VColors.primary.withValues(alpha: 0.3)
                      : (pressed ? Colors.white10 : null),
                ),
                child:
                    Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(a.icon,
                      size: 22,
                      color: a.selected ? VColors.accent : Colors.white),
                  const SizedBox(height: 2),
                  Text(a.label,
                      style: const TextStyle(
                          fontSize: 11, color: VColors.textSecondary)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

// ===========================================================================
// OVERLAYS: BOTTOM SHEET, DIALOG, POPUP
// ===========================================================================

Future<T?> showLiquidGlassBottomSheet<T>(BuildContext context,
    {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
          8, 0, 8, 8 + MediaQuery.of(ctx).viewInsets.bottom),
      child: GlassSurface(
        radius: 32,
        blur: 32,
        fillAlpha: 0.10,
        child: Column(mainAxisSize: Main
