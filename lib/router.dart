// lib/router.dart

import 'package:go_router/go_router.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/blog_create_screen.dart';
import 'screens/blog_detail_screen.dart';
import 'supabase_config.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  redirect: (context, state) {
    final session = supabase.auth.currentSession;
    final isLoggedIn = session != null;
    final isAuthRoute =
        state.matchedLocation == '/login' || state.matchedLocation == '/splash';

    // Not logged in and trying to access a protected route
    if (!isLoggedIn && !isAuthRoute) return '/login';

    // Logged in but on auth page — send to home
    if (isLoggedIn && state.matchedLocation == '/login') return '/home';

    return null; // no redirect needed
  },
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(
        path: '/add',
        builder: (context, state) => const BlogCreateScreen(id: null)),
    GoRoute(
        path: '/edit/:id',
        builder: (context, state) =>
            BlogCreateScreen(id: state.pathParameters['id'])),
    GoRoute(
        path: '/blog/:id',
        builder: (context, state) =>
            BlogDetailScreen(id: state.pathParameters['id']!)),
  ],
);
