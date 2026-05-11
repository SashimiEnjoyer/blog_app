import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/blog.dart';
import '../repositories/blog_repositories.dart';
import '../supabase_config.dart';

// ---------------------------------------------------------------------------
// BlogNotifier — the brain of the app.
//
// Extends AsyncNotifier so we get loading / error / data states for free.
// Every method that touches the database is defined here, keeping widgets
// completely free of business logic.
// ---------------------------------------------------------------------------
class BlogNotifier extends AsyncNotifier<List<Blog>> {
  // Called once when the provider is first watched.
  // Returns the initial list of blogs from Supabase.
  @override
  Future<List<Blog>> build() async {
    return _repository.fetchAll();
  }

  // Convenience getter — avoids repeating ref.read(...) everywhere
  BlogRepository get _repository => ref.read(blogRepositoryProvider);

  // -------------------------------------------------------------------------
  // Add a new blog with the given title and content  , then refresh the list.
  // Optimistically appends to the local list before the server responds.
  // -------------------------------------------------------------------------
  Future<void> addBlog(String title, String content) async {
    if (title.trim().isEmpty) return;

    // Keep the previous list so we can roll back on error
    final previous = state;

    // Optimistic update — show the change immediately
    state = AsyncData([
      Blog(
        id: 'temp-${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim(),
        content: content.trim(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        author: supabase.auth.currentUser?.email ?? 'Unknown',
      ),
      ...state.value ?? [],
    ]);

    try {
      final newBlog = await _repository.insert(Blog(
        id: '',
        title: title.trim(),
        content: content.trim(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        author: supabase.auth.currentUser?.email ?? 'Unknown',
      ));

      // Replace the temp entry with the real one from Supabase
      state = AsyncData([
        newBlog,
        ...?state.value?.where((t) => !t.id.startsWith('temp-')),
      ]);
    } catch (e, st) {
      // Roll back on failure
      state = AsyncError(e, st);
      // Restore previous state after showing error
      await Future.delayed(const Duration(seconds: 2));
      state = previous;
    }
  }

  // -------------------------------------------------------------------------
  // Edit Blog
  // -------------------------------------------------------------------------

  Future<void> updateBlog(String id, Blog newBlog) async {
    final original = state.value?.firstWhere((t) => t.id == id);

    // Optimistic update
    state = AsyncData(
      state.value
              ?.map((t) => t.id == id
                  ? t.copyWith(
                      title: newBlog.title.trim(),
                      content: newBlog.content.trim(),
                      updatedAt: DateTime.now(),
                    )
                  : t)
              .toList() ??
          [],
    );

    try {
      await _repository.updateBlog(id, newBlog);
      ref.invalidateSelf();
    } catch (_) {
      // Roll back
      if (original != null) {
        state = AsyncData(
          state.value?.map((t) => t.id == id ? original : t).toList() ?? [],
        );
      }
    }
  }

  // -------------------------------------------------------------------------
  // Delete a blog
  // -------------------------------------------------------------------------
  Future<void> deleteBlog(String id) async {
    final removed = state.value?.firstWhere((t) => t.id == id);

    // Optimistic removal
    state = AsyncData(state.value?.where((t) => t.id != id).toList() ?? []);

    try {
      await _repository.delete(id);
    } catch (_) {
      // Restore the item if delete failed
      if (removed != null) {
        state = AsyncData([removed, ...?state.value]);
      }
    }
  }

  // -------------------------------------------------------------------------
  // Fetch a blog by ID
  // -------------------------------------------------------------------------
  Future<Blog> fetchById(String id) async {
    return ref.read(blogRepositoryProvider).fetchById(id);
  }

  // -------------------------------------------------------------------------
  // Refresh from server
  // -------------------------------------------------------------------------
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.fetchAll());
  }
}

// ---------------------------------------------------------------------------
// Fetch a single blog by ID. Used on the detail screen.
// ---------------------------------------------------------------------------
final blogByIdProvider = FutureProvider.family<Blog, String>(
  (ref, id) async {
    final repository = ref.read(blogRepositoryProvider);
    return repository.fetchById(id); // delegates to repository
  },
);

// ---------------------------------------------------------------------------
// The single global provider — every widget calls ref.watch(blogListProvider)
// ---------------------------------------------------------------------------
final blogListProvider = AsyncNotifierProvider<BlogNotifier, List<Blog>>(
  BlogNotifier.new,
);

// ---------------------------------------------------------------------------
// Derived providers — computed views of the main list.
// These never trigger extra database calls; they just filter the cached list.
// ---------------------------------------------------------------------------

// Only pending blogs
final loadlAllBlogsProvider = Provider<List<Blog>>((ref) {
  final blogs = ref.watch(blogListProvider).value ?? [];
  return blogs;
});

final loadMyBlogsProvider = Provider<List<Blog>>((ref) {
  final blogs = ref.watch(blogListProvider).value ?? [];
  final currentUserEmail = supabase.auth.currentUser?.email;
  return blogs.where((b) => b.author == currentUserEmail).toList();
});
