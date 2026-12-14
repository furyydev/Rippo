import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';

/// Static lighting lives behind the safe area and all interactive surfaces.
class Atmosphere extends StatelessWidget {
  const Atmosphere({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(child: CustomPaint(painter: _LightPainter())),
      child,
    ],
  );
}

class _LightPainter extends CustomPainter {
  const _LightPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(RippoTheme.night, BlendMode.src);
    void light(Rect bounds, List<Color> colors, List<double> stops) {
      canvas.save();
      canvas.translate(bounds.center.dx, bounds.center.dy);
      canvas.scale(bounds.width / 2, bounds.height / 2);
      const unit = Rect.fromLTRB(-1, -1, 1, 1);
      canvas.drawRect(
        unit,
        Paint()
          ..shader = RadialGradient(
            radius: .5,
            colors: colors,
            stops: stops,
          ).createShader(unit),
      );
      canvas.restore();
    }

    light(
      Rect.fromCenter(
        center: Offset(size.width * .59, size.height * .31),
        width: size.width * 1.25,
        height: size.height * .52,
      ),
      RippoTheme.ambientLight,
      const [0, .34, 1],
    );
    light(
      Rect.fromCenter(
        center: Offset(size.width * .5, size.height * 1.10),
        width: size.width * 2.2,
        height: size.height * .84,
      ),
      RippoTheme.floorLight,
      const [0, .25, .55, .8, 1],
    );
  }

  @override
  bool shouldRepaint(_LightPainter oldDelegate) => false;
}

class GlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool frost, dense, lit;
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = RippoTheme.corner,
    this.frost = false,
    this.dense = false,
    this.lit = false,
  });

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    final highContrast = MediaQuery.highContrastOf(context);
    Widget pane = AnimatedContainer(
      duration: RippoTheme.timing(context, RippoTheme.press),
      decoration: BoxDecoration(
        borderRadius: corners,
        gradient: LinearGradient(
          begin: lit ? Alignment.topCenter : Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highContrast
              ? const [RippoTheme.glass, RippoTheme.navy]
              : dense
              ? RippoTheme.cardTint
              : lit
              ? RippoTheme.glassLitTint
              : RippoTheme.glassTint,
          stops: highContrast ? null : const [0, .28, .76, 1],
        ),
        border: Border.all(
          color: lit
              ? RippoTheme.ice.withValues(alpha: .62)
              : const Color(0x484DC4FF),
          width: .8,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: corners,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x4DD3E9FC),
              Color(0x00D3E9FC),
              Color(0x003B6484),
              Color(0x3075AADB),
            ],
            stops: [0, .08, .9, 1],
          ),
        ),
        child: child,
      ),
    );
    if (frost &&
        !highContrast &&
        const bool.fromEnvironment('RIPPO_GLASS_BLUR', defaultValue: true)) {
      pane = BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: RippoTheme.blur,
          sigmaY: RippoTheme.blur,
        ),
        child: pane,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: const [RippoTheme.shadow],
      ),
      child: ClipRRect(borderRadius: corners, child: pane),
    );
  }
}

class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.tooltip,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
  });
  final Widget child;
  final VoidCallback? onPressed;
  final String? tooltip;
  final EdgeInsets padding;
  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final duration = RippoTheme.timing(context, RippoTheme.press);
    Widget button = Semantics(
      button: true,
      enabled: widget.onPressed != null,
      child: AnimatedScale(
        scale: down ? .97 : 1,
        duration: duration,
        curve: RippoTheme.ease,
        child: GlassSurface(
          radius: RippoTheme.pill,
          lit: down,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(RippoTheme.pill),
              onHighlightChanged: (value) => setState(() => down = value),
              onTap: widget.onPressed == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      widget.onPressed!();
                    },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: widget.padding,
                  child: Center(widthFactor: 1, child: widget.child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
