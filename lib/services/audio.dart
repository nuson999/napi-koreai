import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays the bundled clips. A missing or broken clip must never stop a lesson,
/// so failures are only logged.
class Audio {
  final AudioPlayer _player = AudioPlayer();
  int _token = 0;

  Future<void> play(String id) async {
    _token++;
    await _start(id);
  }

  Future<void> _start(String id) async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/$id.mp3'));
    } catch (e) {
      debugPrint('Audio $id: $e');
    }
  }

  /// Plays clips one after another. [onStart] gets each index, then null at the end.
  Future<void> playAll(List<String> ids, void Function(int?) onStart) async {
    final token = ++_token;
    for (var i = 0; i < ids.length; i++) {
      if (token != _token) return;
      onStart(i);
      final done = _player.onPlayerComplete.first.timeout(
        const Duration(seconds: 15),
        onTimeout: () {},
      );
      await _start(ids[i]);
      await done;
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    if (token == _token) onStart(null);
  }

  Future<void> stop() async {
    _token++;
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('Audio stop: $e');
    }
  }
}
