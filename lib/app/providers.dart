import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/session.dart';

/// Supplied in main.dart once Supabase is initialised.
final supabaseProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError('supabaseProvider must be overridden'),
);

final sessionProvider = Provider<AppSession>((ref) {
  final s = AppSession(ref.watch(supabaseProvider));
  ref.onDispose(s.dispose);
  return s;
});
