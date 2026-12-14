import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import 'glass.dart';

class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.focus,
    required this.sending,
    required this.onSend,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      final transition = RippoTheme.timing(context, RippoTheme.shift);
      return Center(
        child: AnimatedContainer(
          duration: transition,
          curve: RippoTheme.ease,
          width: sending ? 214 : area.maxWidth,
          child: ListenableBuilder(
            listenable: focus,
            builder: (context, _) => GlassSurface(
              frost: true,
              radius: RippoTheme.pill,
              lit: focus.hasFocus,
              child: AnimatedSize(
                duration: transition,
                alignment: Alignment.bottomCenter,
                child: sending
                    ? Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 17,
                          ),
                          child: Text(
                            'Analyzing repository…',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(20, 3, 5, 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: controller,
                                focusNode: focus,
                                minLines: 1,
                                maxLines: 4,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => onSend(),
                                decoration: const InputDecoration.collapsed(
                                  hintText: 'Ask about this repository',
                                  hintStyle: RippoTheme.caption,
                                ),
                              ),
                            ),
                            ValueListenableBuilder(
                              valueListenable: controller,
                              builder: (context, value, _) => IconButton(
                                tooltip: 'Send',
                                onPressed: value.text.trim().isEmpty
                                    ? null
                                    : onSend,
                                icon: const Icon(Icons.arrow_upward_rounded),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
