import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../onboarding/profile.dart';
import '../onboarding/profile_repository.dart';

enum SessionStatus { loading, signedOut, needsProfile, ready, error }

/// Tracks sign-in state and whether the user has finished registration.
/// The router listens to it to decide which screen to show.
class AppSession extends ChangeNotifier {
  AppSession(this._client) : profiles = ProfileRepository(_client) {
    _sub = _client.auth.onAuthStateChange.listen((_) => refresh());
    refresh();
  }

  final SupabaseClient _client;
  final ProfileRepository profiles;
  late final StreamSubscription<AuthState> _sub;

  SessionStatus status = SessionStatus.loading;
  Profile? profile;

  Future<void> refresh() async {
    if (_client.auth.currentSession == null) {
      profile = null;
      status = SessionStatus.signedOut;
    } else {
      try {
        profile = await profiles.fetchMine();
        status = profile == null
            ? SessionStatus.needsProfile
            : SessionStatus.ready;
      } catch (_) {
        status = SessionStatus.error;
      }
    }
    notifyListeners();
  }

  Future<void> signOut() => _client.auth.signOut();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
