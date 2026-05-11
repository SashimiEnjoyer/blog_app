// lib/screens/blog_create_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../supabase_config.dart';
import '../providers/blog_provider.dart';
import '../models/blog.dart';

class BlogCreateScreen extends ConsumerStatefulWidget {
  final String? id;
  const BlogCreateScreen({super.key, required this.id});

  @override
  ConsumerState<BlogCreateScreen> createState() => _BlogCreateScreenState();
}

class _BlogCreateScreenState extends ConsumerState<BlogCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  bool _isLoading = false;
  bool _isFetching = false;
  Blog? _existingBlog;
  String? _errorMessage;

  // track word count live
  int _wordCount = 0;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.id != null) _loadExistingBlog();

    // listen to content changes for live word/char count
    _contentController.addListener(() {
      final text = _contentController.text;
      setState(() {
        _charCount = text.length;
        _wordCount =
            text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;
      });
    });
  }

  Future<void> _loadExistingBlog() async {
    setState(() => _isFetching = true);
    try {
      final blog =
          await ref.read(blogListProvider.notifier).fetchById(widget.id!);
      _existingBlog = blog;
      _titleController.text = blog.title;
      _contentController.text = blog.content;
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      setState(() => _isFetching = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit(String? blogId) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      if (widget.id != null) {
        await ref.read(blogListProvider.notifier).updateBlog(
            widget.id!,
            _existingBlog!.copyWith(
              title: _titleController.text,
              content: _contentController.text,
            ));
      } else {
        await ref.read(blogListProvider.notifier).addBlog(
              _titleController.text,
              _contentController.text,
            );
      }

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(blogId == null ? 'Blog published!' : 'Blog updated!'),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.id != null;
    final theme = Theme.of(context);
    final color = theme.colorScheme;

    // show loading spinner while fetching existing blog
    if (_isFetching) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: color.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,

        // X button to discard changes and go back
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: color.onSurface),
          onPressed: () => _confirmDiscard(context),
          tooltip: 'Discard',
        ),

        // title shows mode
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Edit Blog' : 'New Blog',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            // draft label
            Text(
              isEditing ? 'Editing draft' : 'Unsaved draft',
              style: theme.textTheme.labelSmall?.copyWith(
                color: color.onSurface.withOpacity(0.4),
              ),
            ),
          ],
        ),

        actions: [
          // CHANGED: publish button in app bar instead of bottom button
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : FilledButton.icon(
                    onPressed: () => _submit(widget.id),
                    icon: Icon(
                      isEditing ? Icons.check_rounded : Icons.send_rounded,
                      size: 16,
                    ),
                    label: Text(isEditing ? 'Update' : 'Publish'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (supabase.auth.currentUser?.email?.substring(0, 1) ??
                                '?')
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: color.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    supabase.auth.currentUser?.email?.split('@').first ??
                        'Unknown',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _titleController,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'Blog title...',
                  hintStyle: theme.textTheme.headlineSmall?.copyWith(
                    color: color.onSurface.withOpacity(0.25),
                    fontWeight: FontWeight.w800,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                maxLines: null, // expands with content
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter a title' : null,
              ),

              Divider(color: color.outlineVariant, height: 32),

              TextFormField(
                controller: _contentController,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: color.onSurface.withOpacity(0.85),
                  height: 1.8,
                ),
                decoration: InputDecoration(
                  hintText: 'Write your story here...',
                  hintStyle: theme.textTheme.bodyLarge?.copyWith(
                    color: color.onSurface.withOpacity(0.25),
                    height: 1.8,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                maxLines: null, // grows with content
                minLines: 12,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter content' : null,
              ),
              const SizedBox(height: 16),

              // live word + char count bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: color.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.text_fields_rounded,
                        size: 14, color: color.onSurface.withOpacity(0.4)),
                    const SizedBox(width: 6),
                    Text(
                      '$_wordCount words',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color.onSurface.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.abc_rounded,
                        size: 14, color: color.onSurface.withOpacity(0.4)),
                    const SizedBox(width: 4),
                    Text(
                      '$_charCount characters',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color.onSurface.withOpacity(0.5),
                      ),
                    ),
                    const Spacer(),
                    // estimated read time
                    Text(
                      '~${(_wordCount / 200).ceil()} min read',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // error message with icon
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          size: 16, color: color.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                              color: color.onErrorContainer, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // confirm discard dialog — prevents accidental loss of work
  void _confirmDiscard(BuildContext context) {
    final hasContent =
        _titleController.text.isNotEmpty || _contentController.text.isNotEmpty;

    // if empty, just pop without asking
    if (!hasContent) {
      context.pop();
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Discard changes?'),
        content: const Text(
            'You have unsaved changes. Are you sure you want to leave?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop();
            },
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }
}
