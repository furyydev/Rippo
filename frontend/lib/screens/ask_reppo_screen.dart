import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../core/app_theme.dart';
import '../models/chat_model.dart';
import '../models/repo_model.dart';
import '../services/api_service.dart';
import '../widgets/chat_composer.dart';
import '../widgets/energy_orb_placeholder.dart';
import '../widgets/glass.dart';
import '../widgets/question_selector.dart';

class AskReppoScreen extends StatefulWidget {
  const AskReppoScreen({super.key, required this.repository, this.api});
  final RepoModel repository;
  final ApiService? api;
  @override
  State<AskReppoScreen> createState() => _AskReppoScreenState();
}

class _AskReppoScreenState extends State<AskReppoScreen> {
  final input = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  final messages = <ChatBubbleModel>[];
  late final api = widget.api ?? ApiService();
  int? session;
  bool sending = false;
  bool hasError = false;
  bool conversation = false;

  Future<void> send({bool retry = false}) async {
    final prompt = retry
        ? messages.lastWhere((m) => m.isUser).content
        : input.text.trim();
    if (prompt.isEmpty || sending) return;
    setState(() {
      if (retry) {
        messages.removeLast();
      } else {
        messages.add(ChatBubbleModel(content: prompt, isUser: true));
      }
      hasError = false;
      sending = true;
    });
    if (!retry) input.clear();
    focus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
    try {
      final repo = widget.repository;
      session ??= (await api.createChatSession(repo.owner, repo.name)).id;
      if (!mounted) return;
      final reply = await api.sendChatMessage(
        owner: repo.owner,
        repoName: repo.name,
        chatSessionId: session!,
        message: prompt,
      );
      if (!mounted) return;
      setState(() {
        messages.add(
          ChatBubbleModel(content: reply.assistantMessage, isUser: false),
        );
        conversation = true;
        sending = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        messages.add(
          ChatBubbleModel(
            content: 'Could not get a response.\n$error',
            isUser: false,
          ),
        );
        conversation = true;
        hasError = true;
        sending = false;
      });
    }
  }

  void selectQuestion(String question) {
    input.value = TextEditingValue(
      text: question,
      selection: TextSelection.collapsed(offset: question.length),
    );
    focus.requestFocus();
  }

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  Widget intro(String repository) => LayoutBuilder(
    builder: (context, area) {
      final size = math.min(186.0, MediaQuery.sizeOf(context).width * .44);
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: area.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ValueListenableBuilder(
                valueListenable: input,
                builder: (_, value, _) => EnergyOrbPlaceholder(
                  size: size,
                  state: sending
                      ? OrbState.processing
                      : value.text.isEmpty
                      ? OrbState.idle
                      : OrbState.typing,
                ),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: RippoTheme.timing(context, RippoTheme.shift),
                child: sending
                    ? Padding(
                        key: const ValueKey('submitted'),
                        padding: const EdgeInsets.all(16),
                        child: SelectableText(
                          messages.first.content,
                          maxLines: 4,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            repository,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: RippoTheme.caption,
                          ),
                          const SizedBox(height: 6),
                          const Text('Ask Rippo.', style: RippoTheme.title),
                          const SizedBox(height: 18),
                          ListenableBuilder(
                            listenable: Listenable.merge([input, focus]),
                            builder: (_, _) => QuestionSelector(
                              paused:
                                  sending ||
                                  input.text.isNotEmpty ||
                                  focus.hasFocus,
                              onSelect: selectQuestion,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget transcript() => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: RippoTheme.timing(context, RippoTheme.reveal),
    curve: RippoTheme.ease,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, (1 - t) * 22),
        child: Transform.scale(
          scaleY: .92 + t * .08,
          scaleX: .98 + t * .02,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
    ),
    child: GlassSurface(
      child: ListView.builder(
        controller: scroll,
        padding: const EdgeInsets.all(18),
        itemCount: messages.length,
        itemBuilder: (context, index) {
          final item = messages[index];
          if (item.isUser) {
            return Align(
              alignment: Alignment.centerRight,
              child: Container(
                margin: const EdgeInsets.only(left: 28, bottom: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: RippoTheme.glass.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: SelectableText(item.content),
              ),
            );
          }
          return TweenAnimationBuilder<double>(
            key: ValueKey(index),
            tween: Tween(begin: .0, end: 1),
            duration: RippoTheme.timing(context, RippoTheme.shift),
            builder: (_, t, child) => Opacity(opacity: t, child: child),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarkdownBody(
                    data: item.content,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: const TextStyle(
                        color: RippoTheme.ink,
                        height: 1.5,
                        fontSize: 15,
                      ),
                      code: const TextStyle(
                        fontFamily: 'monospace',
                        color: RippoTheme.ice,
                        backgroundColor: RippoTheme.navy,
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: RippoTheme.navy,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  if (index == messages.length - 1 && hasError)
                    TextButton(
                      onPressed: () => send(retry: true),
                      child: const Text('Try again'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final repository = '${widget.repository.owner}/${widget.repository.name}';
    return Scaffold(
      body: Atmosphere(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassButton(
                          tooltip: 'Back',
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.maybePop(context),
                          child: const Icon(Icons.arrow_back_rounded, size: 20),
                        ),
                        if (conversation) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              repository,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: RippoTheme.caption,
                            ),
                          ),
                          ValueListenableBuilder(
                            valueListenable: input,
                            builder: (_, value, _) => EnergyOrbPlaceholder(
                              size: 46,
                              state: sending
                                  ? OrbState.processing
                                  : value.text.isNotEmpty
                                  ? OrbState.typing
                                  : hasError
                                  ? OrbState.error
                                  : OrbState.responseReady,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: conversation ? transcript() : intro(repository),
                    ),
                    const SizedBox(height: 14),
                    ChatComposer(
                      controller: input,
                      focus: focus,
                      sending: sending,
                      onSend: send,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
