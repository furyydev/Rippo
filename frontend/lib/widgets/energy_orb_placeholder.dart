import 'package:flutter/material.dart';

enum OrbState { idle, typing, processing, responseReady, error }

/// Replace the inner visual with EnergyOrb(state: state) when available.
/// The outer square includes an 11% inset on each edge for future bloom.
class EnergyOrbPlaceholder extends StatelessWidget {
  const EnergyOrbPlaceholder({
    super.key,
    required this.size,
    required this.state,
  });
  final double size;
  final OrbState state;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: FractionallySizedBox(
        widthFactor: .78,
        heightFactor: .78,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              center: Alignment(.48, -.48),
              radius: .94,
              colors: [
                Color(0xFF264667),
                Color(0xFF122A45),
                Color(0xFF081321),
                Color(0xFF102339),
              ],
              stops: [0, .42, .82, 1],
            ),
            border: Border.all(color: const Color(0x48447099), width: .9),
            boxShadow: const [
              BoxShadow(color: Color(0x49224670), blurRadius: 22),
            ],
          ),
        ),
      ),
    ),
  );
}
