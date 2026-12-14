import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';
import '../models/repo_model.dart';
import 'repository_card.dart';

class RepositoryDeck extends StatefulWidget {
  const RepositoryDeck({
    super.key,
    required this.repositories,
    required this.index,
    required this.onChange,
    required this.onAnalyze,
    required this.onBrowse,
  });
  final List<RepoModel> repositories;
  final int index;
  final ValueChanged<int> onChange;
  final ValueChanged<RepoModel> onAnalyze, onBrowse;
  @override
  State<RepositoryDeck> createState() => _RepositoryDeckState();
}

class _RepositoryDeckState extends State<RepositoryDeck>
    with SingleTickerProviderStateMixin {
  late final displacement = AnimationController.unbounded(vsync: this);
  bool exiting = false;
  bool tracking = false;
  int step = 1;

  int indexAt(int depth) =>
      (widget.index + depth * step) % widget.repositories.length;
  bool get atRest =>
      !exiting && !displacement.isAnimating && displacement.value.abs() < .5;

  Future<void> advance(double direction, {bool previous = false}) async {
    if (exiting || widget.repositories.length < 2) return;
    setState(() {
      exiting = true;
      step = previous ? -1 : 1;
    });
    final target = direction * MediaQuery.sizeOf(context).width * 1.3;
    try {
      await displacement
          .animateTo(
            target,
            duration: RippoTheme.timing(context, RippoTheme.shift),
            curve: Curves.easeOutQuad,
          )
          .orCancel;
      if (!mounted) return;
      HapticFeedback.lightImpact();
      widget.onChange(indexAt(1));
      displacement.value = 0;
      setState(() {
        exiting = false;
        step = 1;
      });
    } on TickerCanceled {
      // Disposing the route cancels the outstanding exit.
    }
  }

  void release(double width, double velocity) {
    if (exiting) return;
    final dx = displacement.value;
    final fling =
        velocity.abs() > 820 && (dx.abs() < 12 || dx.sign == velocity.sign);
    if (dx.abs() > width * .30 || fling) {
      advance(fling ? velocity.sign : dx.sign);
    } else if (MediaQuery.disableAnimationsOf(context)) {
      displacement.value = 0;
    } else {
      displacement.animateWith(
        SpringSimulation(RippoTheme.spring, dx, 0, velocity),
      );
    }
  }

  @override
  void dispose() {
    displacement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.repositories.length;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, area) {
              final width = area.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: count < 2
                    ? null
                    : (_) {
                        tracking = !exiting;
                        if (tracking) displacement.stop();
                      },
                onHorizontalDragUpdate: count < 2
                    ? null
                    : (drag) {
                        if (tracking) displacement.value += drag.delta.dx;
                      },
                onHorizontalDragEnd: count < 2
                    ? null
                    : (drag) {
                        if (tracking) release(width, drag.primaryVelocity ?? 0);
                        tracking = false;
                      },
                onHorizontalDragCancel: count < 2
                    ? null
                    : () {
                        if (tracking) {
                          tracking = false;
                          displacement.animateTo(
                            0,
                            duration: RippoTheme.timing(
                              context,
                              RippoTheme.shift,
                            ),
                            curve: RippoTheme.ease,
                          );
                        }
                      },
                child: Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      for (
                        int layer = math.min(3, count) - 1;
                        layer >= 0;
                        layer--
                      )
                        _layer(layer, width),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (count > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous repository',
                onPressed: exiting ? null : () => advance(1, previous: true),
                icon: const Icon(Icons.chevron_left, size: 20),
              ),
              Semantics(
                liveRegion: true,
                label: 'Repository ${widget.index + 1} of $count',
                child: ExcludeSemantics(
                  child: Text(
                    '${widget.index + 1} / $count',
                    style: RippoTheme.caption,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next repository',
                onPressed: exiting ? null : () => advance(-1),
                icon: const Icon(Icons.chevron_right, size: 20),
              ),
            ],
          ),
      ],
    );
  }

  Widget _layer(int layer, double width) {
    final repository = widget.repositories[indexAt(layer)];
    return AnimatedBuilder(
      key: ValueKey(repository.githubUrl),
      animation: displacement,
      child: RepaintBoundary(
        child: RepositoryCard(
          repository: repository,
          onAnalyze: () {
            if (atRest) widget.onAnalyze(repository);
          },
          onBrowse: () {
            if (atRest) widget.onBrowse(repository);
          },
        ),
      ),
      builder: (context, child) {
        final dx = displacement.value;
        final progress = (dx.abs() / (width * .83)).clamp(0.0, 1.0);
        final depth = layer == 0 ? 0.0 : layer - progress;
        final rotation = MediaQuery.disableAnimationsOf(context)
            ? 0.0
            : -(dx / width).clamp(-1.0, 1.0) * .23;
        return ExcludeFocus(
          excluding: layer != 0 || exiting,
          child: ExcludeSemantics(
            excluding: layer != 0,
            child: IgnorePointer(
              ignoring: layer != 0 || exiting,
              child: Transform.translate(
                offset: Offset(layer == 0 ? dx : 0, -depth * 11),
                child: Transform.rotate(
                  angle: layer == 0 ? rotation : 0,
                  child: Transform.scale(
                    scale: 1 - depth * .055,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
