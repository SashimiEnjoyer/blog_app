// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/blog_provider.dart';
import '../supabase_config.dart';
import '../widgets/blog_item.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: _buildAppBar(context, ref),
        body: const Expanded(
          child: TabBarView(
            children: [_LoadAllBlogTab(), _LoadMyBlogTab()],
          ),
        ),
        floatingActionButton: _BuildFAB(
          onPressed: () async {
            await context.push('/add');
            ref.invalidate(blogListProvider);
          },
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final user = supabase.auth.currentUser;

    return AppBar(
      // gradient background on app bar
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.primary, color.secondary],
          ),
        ),
      ),
      backgroundColor: Colors.transparent,
      foregroundColor: color.onPrimary,
      elevation: 0,

      // subtitle under the title
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BlogSpace',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
          ),
          // greeting subtitle
          Text(
            'Hello, ${user?.email?.split('@').first ?? 'there'} 👋',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: color.onPrimary.withOpacity(0.8),
            ),
          ),
        ],
      ),

      actions: [
        // search icon button
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () {}, // hook up search later
          tooltip: 'Search blogs',
        ),

        // avatar popup menu with sign out option
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: PopupMenuButton(
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.onPrimary.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.onPrimary.withOpacity(0.4),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  (user?.email?.substring(0, 1) ?? '?').toUpperCase(),
                  style: TextStyle(
                    color: color.onPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            itemBuilder: (context) => <PopupMenuEntry>[
              // user info header in popup
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Signed in as',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.email ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Sign out'),
                  ],
                ),
              ),
            ],
            onSelected: (value) async {
              if (value == 'signout') {
                await supabase.auth.signOut();
                if (context.mounted) context.go('/login');
              }
            },
          ),
        ),
      ],

      // custom styled tab bar
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          height: 40,
          decoration: BoxDecoration(
            color: color.onPrimary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TabBar(
            indicator: BoxDecoration(
              color: color.onPrimary,
              borderRadius: BorderRadius.circular(10),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: color.primary,
            unselectedLabelColor: color.onPrimary,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: [
              _buildTab(ref, 'All Blogs', isPending: true),
              _buildTab(ref, 'My Blogs', isPending: false),
            ],
          ),
        ),
      ),
    );
  }

  // tab now shows count badge with better styling
  Widget _buildTab(WidgetRef ref, String label, {required bool isPending}) {
    final count = ref
        .watch(isPending ? loadlAllBlogsProvider : loadMyBlogsProvider)
        .length;

    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                // uses primary color instead of white24
                color: Colors.black.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stats summary bar — shows total and my blog count
// ---------------------------------------------------------------------------
class _StatsBar extends StatelessWidget {
  final WidgetRef ref;
  const _StatsBar({required this.ref});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final allCount = ref.watch(loadlAllBlogsProvider).length;
    final myCount = ref.watch(loadMyBlogsProvider).length;

    if (allCount == 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // total blogs
          Expanded(
            child: _StatItem(
              icon: Icons.article_rounded,
              value: '$allCount',
              label: 'Total blogs',
              color: color.primary,
            ),
          ),
          // divider
          Container(
            width: 1,
            height: 32,
            color: color.outlineVariant,
          ),
          // my blogs
          Expanded(
            child: _StatItem(
              icon: Icons.person_rounded,
              value: '$myCount',
              label: 'My blogs',
              color: color.secondary,
            ),
          ),
          // divider
          Container(
            width: 1,
            height: 32,
            color: color.outlineVariant,
          ),
          // other authors
          Expanded(
            child: _StatItem(
              icon: Icons.people_rounded,
              value: '${allCount - myCount}',
              label: 'From others',
              color: color.tertiary,
            ),
          ),
        ],
      ),
    );
  }
}

// individual stat item widget
class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// custom FAB widget with better styling
// ---------------------------------------------------------------------------
class _BuildFAB extends StatelessWidget {
  final VoidCallback onPressed;
  const _BuildFAB({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.primary, color.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.primary.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_rounded, color: color.onPrimary, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Write Blog',
                  style: TextStyle(
                    color: color.onPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Load All Tab
// ---------------------------------------------------------------------------
class _LoadAllBlogTab extends ConsumerWidget {
  const _LoadAllBlogTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blogAsync = ref.watch(blogListProvider);
    final blogs = ref.watch(loadlAllBlogsProvider);

    return blogAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorView(
        error: error.toString(),
        onRetry: () => ref.read(blogListProvider.notifier).refresh(),
      ),
      data: (_) {
        if (blogs.isEmpty) {
          return const _EmptyView(
            icon: Icons.article_outlined,
            title: 'No blogs yet',
            message: 'Be the first to write something!',
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(blogListProvider.notifier).refresh(),
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 100),
            itemCount: blogs.length,
            itemBuilder: (_, i) => BlogItem(blog: blogs[i]),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Load My Blogs Tab
// ---------------------------------------------------------------------------
class _LoadMyBlogTab extends ConsumerWidget {
  const _LoadMyBlogTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blogAsync = ref.watch(blogListProvider);
    final blogs = ref.watch(loadMyBlogsProvider);

    return blogAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorView(
        error: error.toString(),
        onRetry: () => ref.read(blogListProvider.notifier).refresh(),
      ),
      data: (_) {
        if (blogs.isEmpty) {
          return const _EmptyView(
            icon: Icons.edit_note_rounded,
            title: "You haven't written yet",
            message: "Tap 'Write Blog' to create your first post!",
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(blogListProvider.notifier).refresh(),
          child: Column(
            children: [
              //added stats summary bar below the app bar
              _StatsBar(ref: ref),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 100),
                  itemCount: blogs.length,
                  itemBuilder: (_, i) => BlogItem(blog: blogs[i]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state — now has a title + message and different icons per tab
// ---------------------------------------------------------------------------
class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String title; // ADDED
  final String message;

  const _EmptyView({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // icon now inside a colored circle container
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: color.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child:
                  Icon(icon, size: 40, color: color.primary.withOpacity(0.5)),
            ),
            const SizedBox(height: 20),
            // title
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: color.onSurface.withOpacity(0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error state — cleaner layout, same logic
// ---------------------------------------------------------------------------
class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // error icon in a colored circle
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: color.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.wifi_off_rounded, //  more descriptive icon
                size: 40,
                color: color.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Could not load blogs',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color.onSurface.withOpacity(0.4),
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
