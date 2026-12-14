import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/i18n/strings.dart';

class Track {
  const Track(this.id, this.slug, this.name);
  final int id;
  final String slug;
  final Tr name;
}

/// The six learning tracks, loaded from curriculum.tracks.
final tracksProvider = FutureProvider<List<Track>>((ref) async {
  final rows = await ref
      .watch(supabaseProvider)
      .schema('curriculum')
      .from('tracks')
      .select()
      .order('sort_order');
  return [
    for (final r in rows)
      Track(
        r['id'] as int,
        r['slug'] as String,
        Tr(
          r['name_en'] as String,
          r['name_ur'] as String,
          r['name_ur_roman'] as String,
        ),
      ),
  ];
});
