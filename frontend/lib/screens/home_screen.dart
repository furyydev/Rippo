import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/external_browser.dart';
import '../models/repo_model.dart';
import '../services/api_service.dart';
import '../widgets/glass.dart';
import '../widgets/repository_deck.dart';
import 'ask_reppo_screen.dart';
import 'repo_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.api});
  final ApiService? api;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final api = widget.api ?? ApiService();
  late Future<GitHubUserModel> user = api.fetchUser();
  late Future<List<RepoModel>> repos = api.fetchRepos();
  int index = 0;

  Future<void> openUrl(String url) async {
    try {
      await ExternalBrowser.launch(url);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open GitHub.')));
    }
  }

  Widget header(GitHubUserModel? account, RepoModel? active) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      GlassButton(
        padding: EdgeInsets.zero,
        tooltip: 'Open GitHub profile',
        onPressed: account == null ? null : () => openUrl(account.profileUrl),
        child: ClipOval(
          child: account?.avatarUrl == null
              ? const Icon(Icons.person_outline)
              : Image.network(
                  account!.avatarUrl!,
                  width: 46,
                  height: 46,
                  cacheWidth: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.person_outline),
                ),
        ),
      ),
      Flexible(
        child: GlassButton(
          onPressed: active == null ? null : () => openUrl(active.githubUrl),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text('View GitHub', textAlign: TextAlign.center)),
              SizedBox(width: 8),
              Icon(Icons.north_east, size: 15),
            ],
          ),
        ),
      ),
    ],
  );

  Widget greeting(AsyncSnapshot<GitHubUserModel> profile) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Hi,', style: RippoTheme.caption),
          if (profile.hasData)
            Text(
              '@${profile.requireData.username}',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: RippoTheme.title,
            ),
          if (profile.hasError)
            TextButton(
              onPressed: () => setState(() => user = api.fetchUser()),
              child: const Text('Retry profile'),
            ),
        ],
      ),
    ),
  );

  Widget deck(AsyncSnapshot<List<RepoModel>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load repositories.'),
            const SizedBox(height: 12),
            GlassButton(
              onPressed: () => setState(() {
                index = 0;
                repos = api.fetchRepos();
              }),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    final items = snapshot.requireData;
    if (items.isEmpty) {
      return const Center(
        child: Text('No repositories found', style: RippoTheme.caption),
      );
    }
    return RepositoryDeck(
      repositories: items,
      index: index,
      onChange: (next) => setState(() => index = next),
      onAnalyze: (repo) => Navigator.push(
        context,
        glassRoute(context, AskReppoScreen(repository: repo, api: api)),
      ),
      onBrowse: (repo) => Navigator.push(
        context,
        glassRoute(context, RepoDetailScreen(repository: repo)),
      ),
    );
  }

  Widget discovery(
    AsyncSnapshot<List<RepoModel>> snapshot,
    AsyncSnapshot<GitHubUserModel> profile,
  ) {
    final items = snapshot.data;
    final active = items == null || items.isEmpty ? null : items[index];
    return LayoutBuilder(
      builder: (context, area) {
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final height = math.max(
          area.maxHeight,
          565 + 165 * (textScale - 1).clamp(0, 3),
        );
        return SingleChildScrollView(
          child: SizedBox(
            height: height.toDouble(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  child: Column(
                    children: [
                      header(profile.data, active),
                      Expanded(flex: 3, child: greeting(profile)),
                      Expanded(
                        flex: 7,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: deck(snapshot),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Atmosphere(
      child: SafeArea(
        child: FutureBuilder<List<RepoModel>>(
          future: repos,
          builder: (context, snapshot) => FutureBuilder<GitHubUserModel>(
            future: user,
            builder: (context, profile) => discovery(snapshot, profile),
          ),
        ),
      ),
    ),
  );
}
