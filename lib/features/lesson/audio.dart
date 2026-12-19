import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/t.dart';

/// Ayah and word audio URLs for one Surah, from the `qf-audio` Edge
/// Function. The phone never sees the Quran Foundation secret, and the
/// audio streams from Quran Foundation's CDN (decision D9: no rehosting).
class SurahAudio {
  const SurahAudio({
    required this.reciter,
    required this.ayahUrls,
    required this.wordUrls,
  });
  final String? reciter;
  final Map<int, String> ayahUrls;

  /// Word clips by Ayah, then by word position.
  final Map<int, List<String>> wordUrls;

  factory SurahAudio.fromJson(Map<String, dynamic> j) {
    final ayahUrls = <int, String>{};
    final wordUrls = <int, List<String>>{};
    for (final a in (j['ayahs'] as List).cast<Map<String, dynamic>>()) {
      final n = a['ayah'] as int;
      if (a['url'] case final String url) ayahUrls[n] = url;
      final words = (a['words'] as List).cast<Map<String, dynamic>>()
        ..sort(
          (x, y) => (x['position'] as int).compareTo(y['position'] as int),
        );
      wordUrls[n] = [for (final w in words) w['url'] as String];
    }
    return SurahAudio(
      reciter: (j['recitation'] as Map?)?['name'] as String?,
      ayahUrls: ayahUrls,
      wordUrls: wordUrls,
    );
  }

  /// The clip for one word, or null. Word clips are matched by position,
  /// so they are used only when Quran Foundation splits the Ayah into the
  /// same number of words as Fahm's text: a mismatch would play the wrong
  /// word, and silence is better than that.
  String? wordUrl(int ayah, int position, int wordCount) {
    final list = wordUrls[ayah];
    if (list == null || list.length != wordCount) return null;
    if (position < 1 || position > list.length) return null;
    return list[position - 1];
  }
}

final surahAudioProvider = FutureProvider.family<SurahAudio, int>((
  ref,
  surah,
) async {
  final res = await ref
      .watch(supabaseProvider)
      .functions
      .invoke('qf-audio', body: {'surah': surah});
  return SurahAudio.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// Plays one clip at a time. An interface so tests need no audio plugin.
abstract class AudioPlayback {
  /// Emits the URL that is playing, or null when stopped.
  Stream<String?> get nowPlaying;
  Future<void> play(String url);
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioPlayback implements AudioPlayback {
  final _player = AudioPlayer();
  final _now = StreamController<String?>.broadcast();
  String? _url;
  late final StreamSubscription<PlayerState> _sub = _player.playerStateStream
      .listen((s) {
        if (s.processingState == ProcessingState.completed) {
          _url = null;
          _now.add(null);
        }
      });

  @override
  Stream<String?> get nowPlaying => _now.stream;

  @override
  Future<void> play(String url) async {
    _sub; // start listening
    await _player.stop();
    _url = url;
    _now.add(url);
    try {
      await _player.setUrl(url);
      await _player.play();
    } catch (_) {
      _url = null;
      _now.add(null);
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    if (_url != null) {
      _url = null;
      _now.add(null);
    }
  }

  @override
  Future<void> dispose() async {
    await _sub.cancel();
    await _now.close();
    await _player.dispose();
  }
}

final audioPlaybackProvider = Provider<AudioPlayback>((ref) {
  final p = JustAudioPlayback();
  ref.onDispose(p.dispose);
  return p;
});

/// A play button for one clip. Disabled, with an explanation, while the
/// URL is missing.
class AudioButton extends ConsumerStatefulWidget {
  const AudioButton({
    super.key,
    required this.url,
    required this.label,
    this.loading = false,
  });
  final String? url;
  final Tr label;
  final bool loading;

  @override
  ConsumerState<AudioButton> createState() => _AudioButtonState();
}

class _AudioButtonState extends ConsumerState<AudioButton> {
  StreamSubscription<String?>? _sub;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(audioPlaybackProvider).nowPlaying.listen((u) {
      if (mounted) setState(() => _playing = u != null && u == widget.url);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    final player = ref.read(audioPlaybackProvider);
    if (_playing) return player.stop();
    try {
      await player.play(widget.url!);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: T(S.audioUnavailable)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: T(widget.label),
      );
    }
    final url = widget.url;
    return OutlinedButton.icon(
      onPressed: url == null ? null : _toggle,
      icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded),
      label: T(url == null ? S.audioUnavailable : widget.label),
    );
  }
}
