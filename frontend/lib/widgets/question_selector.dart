import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class QuestionSelector extends StatefulWidget {
  const QuestionSelector({
    super.key,
    required this.paused,
    required this.onSelect,
  });
  final bool paused;
  final ValueChanged<String> onSelect;
  @override
  State<QuestionSelector> createState() => _QuestionSelectorState();
}

class _QuestionSelectorState extends State<QuestionSelector>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const questions = [
    "What's the frontend structure?",
    'Where is authentication handled?',
    'Explain the project architecture.',
    'What dependencies are being used?',
    'Where are the API endpoints?',
    'How can I run this project locally?',
    'What does this repository do?',
    'Explain the important files.',
    'How is the database connected?',
  ];
  late final AnimationController motion =
      AnimationController(vsync: this, duration: RippoTheme.reveal)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            setState(() => index = (index + 1) % questions.length);
            motion.reset();
          }
        });
  int index = 0;
  Timer? timer;
  bool active = true;
  bool enabled = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    active =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    enabled =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    schedule();
  }

  @override
  void didUpdateWidget(QuestionSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused != widget.paused) schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    schedule();
  }

  void schedule() {
    timer?.cancel();
    if (!active || !enabled || widget.paused) {
      motion.stop();
      return;
    }
    if (motion.value > 0) motion.forward();
    timer = Timer.periodic(
      const Duration(milliseconds: 3600),
      (_) => motion.forward(),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = math.max(
      44.0,
      MediaQuery.textScalerOf(context).scale(16) * 2.7,
    );
    return SizedBox(
      height: row * 3,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: motion,
          builder: (context, _) {
            final progress = RippoTheme.ease.transform(motion.value);
            return Stack(
              children: [
                for (int slot = -1; slot <= 2; slot++)
                  _question(slot, progress, row),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _question(int slot, double progress, double row) {
    final distance = (slot - progress).abs().clamp(0.0, 2.0);
    final question = questions[(index + slot) % questions.length];
    return Positioned(
      top: row * (slot + 1 - progress),
      left: 0,
      right: 0,
      height: row,
      child: Opacity(
        opacity: (1 - .56 * distance).clamp(0, 1),
        child: Transform.scale(
          scale: 1 - .055 * distance,
          child: TextButton(
            onPressed: () => widget.onSelect(question),
            style: TextButton.styleFrom(
              foregroundColor: RippoTheme.ink,
              padding: EdgeInsets.zero,
            ),
            child: Text(
              question,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
