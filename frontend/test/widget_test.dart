import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reppo/core/app_theme.dart';
import 'package:reppo/main.dart';
import 'package:reppo/models/chat_model.dart';
import 'package:reppo/models/repo_model.dart';
import 'package:reppo/screens/home_screen.dart';
import 'package:reppo/services/api_service.dart';
import 'package:reppo/widgets/energy_orb_placeholder.dart';
import 'package:reppo/widgets/question_selector.dart';
import 'package:reppo/widgets/repository_card.dart';
import 'package:reppo/widgets/repository_deck.dart';

class _Api extends ApiService {
  _Api({this.count = 6});
  int count;
  int sessions = 0;
  int repoRequests = 0;
  bool offline = false;
  final calls = <(String, String, int, String)>[];
  var reply = Completer<ChatResponseModel>();

  @override
  Future<GitHubUserModel> fetchUser() async => GitHubUserModel(
    username: 'reader',
    profileUrl: 'https://github.com/reader',
  );
  @override
  Future<List<RepoModel>> fetchRepos() async {
    repoRequests++;
    if (offline) throw Exception('offline');
    return List.generate(
      count,
      (i) => RepoModel.fromJson({
        'owner': {'login': 'owner'},
        'name': 'project-$i',
        'private': i.isOdd,
        'html_url': 'https://github.com/owner/project-$i',
        'description': i.isOdd ? 'A repository description' : null,
        'language': 'Dart',
        'stargazers_count': 2,
      }),
    );
  }

  @override
  Future<ChatSessionModel> createChatSession(
    String owner,
    String repoName,
  ) async {
    sessions++;
    return const ChatSessionModel(id: 42);
  }

  @override
  Future<ChatResponseModel> sendChatMessage({
    required String owner,
    required String repoName,
    required int chatSessionId,
    required String message,
  }) {
    calls.add((owner, repoName, chatSessionId, message));
    return reply.future;
  }
}

void main() {
  const channel = MethodChannel('com.example.reppo/external_browser');
  final urls = <String>[];
  setUp(() {
    urls.clear();
    ApiService.sessionId = null;
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.invalid');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') {
            urls.add(call.arguments['url'] as String);
          }
          return null;
        });
  });
  tearDown(() {
    ApiService.sessionId = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> open(WidgetTester tester, _Api api) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: RippoTheme.dark(),
        home: HomeScreen(api: api),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'login launches OAuth and handles success and failure callbacks',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.text('Getting started'), findsOneWidget);
      await tester.tap(find.text('Continue with GitHub'));
      await tester.pump();
      expect(
        urls.single,
        'https://example.invalid/oauth2/authorization/github',
      );
      Future<void> callback(String uri) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          channel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('authCallback', uri),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
      }

      await callback('rippo://auth/failure');
      expect(find.textContaining('sign-in was unsuccessful'), findsOneWidget);
      await callback('rippo://auth/success?sessionId=test-session');
      expect(ApiService.sessionId, 'test-session');
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'deck tracks drag, springs back and commits one foreground identity per exit',
    (tester) async {
      final api = _Api(count: 100);
      await open(tester, api);
      expect(find.byType(RepositoryCard), findsNWidgets(3));
      final active = find.text('project-0');
      final origin = tester.getCenter(active);
      final gesture = await tester.startGesture(origin);
      await gesture.moveBy(const Offset(24, 0));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(tester.getCenter(active).dx, greaterThan(origin.dx + 10));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(active).dx, closeTo(origin.dx, .1));
      expect(find.text('1 / 100'), findsOneWidget);

      await tester.drag(active, const Offset(-190, 0));
      await tester.pump(const Duration(milliseconds: 30));
      expect(find.text('1 / 100'), findsOneWidget);
      await tester.drag(find.byType(RepositoryDeck), const Offset(170, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 / 100'), findsOneWidget);
      await tester.tap(find.text('View GitHub'));
      expect(urls.last, 'https://github.com/owner/project-1');
      await tester.drag(find.text('project-1'), const Offset(185, 0));
      await tester.pumpAndSettle();
      expect(find.text('3 / 100'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous repository'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 100'), findsOneWidget);
      await tester.tap(find.text('Analyze').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('owner/project-1'), findsOneWidget);
      expect(api.sessions, 0);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 100'), findsOneWidget);
      expect(api.repoRequests, 1);
    },
  );

  testWidgets(
    'empty, single, two-card and retry states keep actions in range',
    (tester) async {
      final api = _Api(count: 0)..offline = true;
      await open(tester, api);
      expect(find.text('Could not load repositories.'), findsOneWidget);
      api.offline = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No repositories found'), findsOneWidget);
      await tester.tap(find.text('View GitHub'));
      expect(urls, isEmpty);
      for (final count in [1, 2]) {
        await tester.pumpWidget(const SizedBox());
        await open(tester, _Api(count: count));
        expect(find.byType(RepositoryCard), findsNWidgets(count));
        expect(
          find.byTooltip('Next repository'),
          count == 1 ? findsNothing : findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'questions rotate, fill a draft and pause; replies retain Markdown and session context',
    (tester) async {
      final api = _Api(count: 1);
      await open(tester, api);
      await tester.tap(find.text('Analyze'));
      await tester.pumpAndSettle();
      const question = 'Where is authentication handled?';
      final before = tester.getCenter(find.text(question));
      await tester.pump(const Duration(milliseconds: 3600));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text(question)).dy,
        lessThan(before.dy - 20),
      );
      await tester.tap(find.text(question));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        question,
      );
      expect(api.calls, isEmpty);
      final orb = tester.widget<EnergyOrbPlaceholder>(
        find.byType(EnergyOrbPlaceholder),
      );
      expect(orb.state, OrbState.typing);
      tester.view.viewInsets = const FakeViewPadding(bottom: 312);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomRight(find.byType(TextField)).dy,
        lessThan(844 - 312),
      );
      final paused = tester.getCenter(find.text(question).first);
      await tester.pump(const Duration(seconds: 4));
      expect(tester.getCenter(find.text(question).first), paused);
      tester.view.resetViewInsets();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Analyzing repository…'), findsOneWidget);
      expect(api.calls.single, ('owner', 'project-0', 42, question));
      const markdown = '## Architecture\n\n```dart\nvoid main() {}\n```';
      api.reply.complete(
        ChatResponseModel(
          assistantMessage: markdown,
          chatSessionId: 42,
          timestamp: DateTime(2026),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<MarkdownBody>(find.byType(MarkdownBody)).data,
        markdown,
      );
      expect(find.byType(QuestionSelector), findsNothing);
      api.reply = Completer();
      await tester.enterText(find.byType(TextField), 'A follow-up');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      api.reply.completeError(Exception('offline'));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      api.reply = Completer();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(api.sessions, 1);
      expect(api.calls.last, ('owner', 'project-0', 42, 'A follow-up'));
      expect(find.byType(MarkdownBody), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      api.reply.complete(
        ChatResponseModel(
          assistantMessage: 'late reply',
          chatSessionId: 42,
          timestamp: DateTime(2026),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reduced motion, large text and a short viewport preserve repository actions',
    (tester) async {
      final api = _Api(count: 2);
      await tester.pumpWidget(
        MaterialApp(
          theme: RippoTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: const TextScaler.linear(1.7),
            ),
            child: child!,
          ),
          home: HomeScreen(api: api),
        ),
      );
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 540);
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();
      final next = find.byTooltip('Next repository');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      await tester.tap(find.text('Analyze').hitTestable());
      await tester.pumpAndSettle();
      final question = find.text("What's the frontend structure?");
      await tester.ensureVisible(question);
      final position = tester.getCenter(question);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.getCenter(question), position);
    },
  );

  testWidgets(
    'inactive app pauses question rotation and resumes on foreground',
    (tester) async {
      await open(tester, _Api(count: 1));
      await tester.tap(find.text('Analyze'));
      await tester.pumpAndSettle();
      final question = find.text("What's the frontend structure?");
      final position = tester.getCenter(question);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.getCenter(question), position);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 3700));
      await tester.pumpAndSettle();
      expect(tester.getCenter(question).dy, lessThan(position.dy));
    },
  );
}
