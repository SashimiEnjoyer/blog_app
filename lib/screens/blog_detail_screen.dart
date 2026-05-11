import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/blog_provider.dart';
import 'package:go_router/go_router.dart';
import '../supabase_config.dart';

class BlogDetailScreen extends ConsumerWidget {
  final String id;
  const BlogDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blogAsync = ref.watch(blogListProvider);
    final blog = blogAsync.value?.firstWhere((b) => b.id == id);
    final isOwner = blog?.author == supabase.auth.currentUser?.email;
    final theme = Theme.of(context);
    final color = theme.colorScheme;

    // ── loading state ──────────────────────────────────────────────────────
    if (blogAsync.isLoading || blog == null) {
      return Scaffold(
        backgroundColor: color.surface,
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // ── format date nicely ─────────────────────────────────────────────────
    final date = blog.createdAt.toLocal();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final formattedDate = '${months[date.month - 1]} ${date.day}, ${date.year}';

    // ── estimate read time ─────────────────────────────────────────────────
    final wordCount = blog.content.split(' ').length;
    final readMinutes = (wordCount / 200).ceil(); // avg 200 words/min

    return Scaffold(
      backgroundColor: color.surface,

      // ── custom app bar ───────────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.pop(),
            child: Container(
              decoration: BoxDecoration(
                color: color.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.arrow_back_rounded, color: color.onSurface),
            ),
          ),
        ),
        actions: [
          // edit button — only visible to the author
          if (isOwner)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push('/edit/${blog.id}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: color.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded,
                          size: 16, color: color.onPrimaryContainer),
                      const SizedBox(width: 6),
                      Text(
                        'Edit',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: color.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── hero header area ─────────────────────────────────────────
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.primaryContainer,
                    color.secondaryContainer,
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // category chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'ARTICLE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // title
                  Text(
                    blog.title,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: color.onPrimaryContainer,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // author row
                  Row(
                    children: [
                      // avatar circle
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: color.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (blog.author.isNotEmpty ? blog.author[0] : '?')
                                .toUpperCase(),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: color.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              blog.author,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: color.onPrimaryContainer,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              formattedDate,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: color.onPrimaryContainer
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── meta row — read time & word count ───────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  _MetaChip(
                    icon: Icons.timer_outlined,
                    label: '$readMinutes min read',
                  ),
                  const SizedBox(width: 8),
                  _MetaChip(
                    icon: Icons.text_fields_rounded,
                    label: '$wordCount words',
                  ),
                ],
              ),
            ),

            // ── divider ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Divider(color: color.outlineVariant),
            ),

            // ── content ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              child: Text(
                blog.content,
                style: theme.textTheme.bodyLarge?.copyWith(
                  height: 1.8,
                  color: color.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ),

            // ── footer ───────────────────────────────────────────────────
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (blog.author.isNotEmpty ? blog.author[0] : '?')
                            .toUpperCase(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: color.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Written by',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: color.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        Text(
                          blog.author,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // edit button in footer (only for author)
                  if (isOwner)
                    TextButton.icon(
                      onPressed: () => context.push('/edit/${blog.id}'),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── small reusable chip for meta info ────────────────────────────────────────
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color.onSurface.withValues(alpha: 0.5)),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color.onSurface.withValues(alpha: 0.6),
                ),
          ),
        ],
      ),
    );
  }
}
