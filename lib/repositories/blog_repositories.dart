// lib/repositories/blog_repositories.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/blog.dart';
import '../supabase_config.dart';

// ---------------------------------------------------------------------------
// Repository class — all database operations live here.
// Widgets never talk to Supabase directly; they go through this class.
// ---------------------------------------------------------------------------
class BlogRepository {
  // Fetch all blogs, newest first
  Future<List<Blog>> fetchAll() async {
    final response = await supabase
        .from('blogs')
        .select()
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((json) => Blog.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  // Fetch a single blog by ID
  Future<Blog> fetchById(String id) async {
    final response =
        await supabase.from('blogs').select().eq('id', id).single();

    return Blog.fromJson(response);
  }

  // Insert a new blog row
  Future<Blog> insert(Blog blog) async {
    final response = await supabase
        .from('blogs')
        .insert({
          'title': blog.title,
          'content': blog.content,
          'created_at': blog.createdAt.toIso8601String(),
          'updated_at': blog.updatedAt.toIso8601String(),
          'author': blog.author,
        })
        .select()
        .single();

    return Blog.fromJson(response);
  }

  // Toggle the is_done column
  Future<void> toggleDone(String id, bool isDone) async {
    await supabase.from('blogs').update({'is_done': isDone}).eq('id', id);
  }

  // Update the title text
  Future<void> updateTitle(String id, String newTitle) async {
    await supabase.from('blogs').update({'title': newTitle}).eq('id', id);
  }

  // Update the blog post
  Future<void> updateBlog(String id, Blog newBlog) async {
    await supabase.from('blogs').update({
      'title': newBlog.title,
      'content': newBlog.content,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // Hard delete a row
  Future<void> delete(String id) async {
    await supabase.from('blogs').delete().eq('id', id);
  }
}

// ---------------------------------------------------------------------------
// Riverpod provider — gives the repository to any widget that needs it.
// Using Provider (not StateNotifier) because the repository itself is
// stateless; state lives in BlogNotifier below.
// ---------------------------------------------------------------------------
final blogRepositoryProvider = Provider<BlogRepository>(
  (ref) => BlogRepository(),
);
