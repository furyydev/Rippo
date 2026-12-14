import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/repo_model.dart';
import 'glass.dart';

class RepositoryCard extends StatelessWidget {
  const RepositoryCard({
    super.key,
    required this.repository,
    required this.onAnalyze,
    required this.onBrowse,
  });
  final RepoModel repository;
  final VoidCallback onAnalyze, onBrowse;

  @override
  Widget build(BuildContext context) {
    final description = repository.description?.trim();
    return GlassSurface(
      dense: true,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  repository.isPrivate ? Icons.lock_outline : Icons.public,
                  size: 15,
                  color: RippoTheme.ice,
                ),
                const SizedBox(width: 7),
                Text(
                  repository.isPrivate ? 'Private' : 'Public',
                  style: RippoTheme.caption,
                ),
                const Spacer(),
                IconButton(
                  onPressed: onBrowse,
                  tooltip: 'Browse repository files and details',
                  icon: const Icon(Icons.folder_open_outlined, size: 21),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        repository.owner,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: RippoTheme.caption,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        repository.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: RippoTheme.title.copyWith(fontSize: 31),
                      ),
                      if (description != null && description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          description,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: RippoTheme.caption,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 18,
              runSpacing: 4,
              children: [
                if (repository.language?.isNotEmpty == true)
                  Text(repository.language!, style: RippoTheme.caption),
                if (repository.stars != null)
                  Text(
                    '☆  ${repository.stars}',
                    semanticsLabel: '${repository.stars} stars',
                    style: RippoTheme.caption,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            GlassButton(
              onPressed: onAnalyze,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Analyze',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  SizedBox(width: 9),
                  Icon(Icons.arrow_forward_rounded, size: 17),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
