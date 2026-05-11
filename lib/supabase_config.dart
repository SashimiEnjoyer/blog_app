// lib/supabase_config.dart

import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://wwlykfpbldwhtfehgoxp.supabase.co';
const supabaseAnonKey = 'sb_publishable_WPouQVHV6bLdO4LuZoP3tw_FXD3Xh32';

// Convenience getter — use anywhere in the app:
SupabaseClient get supabase => Supabase.instance.client;
