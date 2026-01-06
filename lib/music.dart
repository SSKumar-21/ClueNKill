// import 'package:audioplayers/audioplayers.dart';
//
// class MusicController {
//   static final AudioPlayer _player = AudioPlayer();
//
//   /// Plays a given music file (from assets) in a continuous loop.
//   /// Calling this again with a different [name] will stop the current music and play the new one.
//   static Future<void> playMusic(String name) async {
//     try {
//       // Stop any music currently playing
//       await _player.stop();
//
//       // Ensure looping mode every time we play
//       await _player.setReleaseMode(ReleaseMode.loop);
//
//       // Play from assets (e.g., "assets/start.mp3")
//       final path = "$name.mp3";
//       await _player.play(AssetSource(path), volume: 0.7);
//
//       print("🎵 Now playing: $path");
//     } catch (e) {
//       print("❌ Error playing music: $e");
//     }
//   }
//
//   /// Stops any music currently playing
//   static Future<void> stopMusic() async {
//     try {
//       await _player.stop();
//       print("⏹️ Music stopped");
//     } catch (e) {
//       print("❌ Error stopping music: $e");
//     }
//   }
// }

import 'package:audioplayers/audioplayers.dart';

class MusicController {
  static AudioPlayer? _player;

  static Future<void> playMusic(String name) async {
    // stop any existing music first
    await stopMusic();

    // init if null
    _player ??= AudioPlayer();

    try {
      // set to loop mode
      await _player!.setReleaseMode(ReleaseMode.loop);

      // build correct path
      final path = "$name.mp3"; // ✅ must match assets/audio folder

      // play from assets
      await _player!.play(AssetSource(path), volume: 0.8);
      print("🎵 Playing music: $path");
    } catch (e) {
      print("❌ Error playing $name: $e");
    }
  }

  static Future<void> stopMusic() async {
    if (_player != null) {
      await _player!.stop();
      print("⏹️ Music stopped");
    }
  }
}

