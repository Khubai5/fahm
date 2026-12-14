import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile.dart';

class ProfileRepository {
  ProfileRepository(this._client);
  final SupabaseClient _client;

  SupabaseQueryBuilder get _profiles => _client.schema('app').from('profiles');

  Future<Profile?> fetchMine() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _profiles.select().eq('id', uid).maybeSingle();
    return row == null ? null : Profile.fromRow(row);
  }

  Future<bool> usernameAvailable(String username) async {
    final ok = await _client
        .schema('app')
        .rpc('username_available', params: {'p_username': username});
    return ok == true;
  }

  Future<void> create(Profile p) => _profiles.insert(p.toRow());

  Future<void> setMascot(Mascot m) {
    final uid = _client.auth.currentUser!.id;
    return _profiles
        .update({'mascot': m.name, 'mascot_look': '${m.name}-base'})
        .eq('id', uid);
  }
}
