import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TTSService {
  final FlutterTts _flutterTts = FlutterTts();
  double _volume = 1.0; 
  final double _pitch = 1.0; 
  final double _speechRate = 0.5; 

  double get volume => _volume;

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0); 
    await _flutterTts.setVolume(_volume);
  }

  Future<void> speak(String text, WidgetRef ref) async {
    // iOS: the default category is muted by the silent switch, and Read mode's
    // recorder leaves the session record-only. So set it before every utterance.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP],
      );
    }
    await _flutterTts.setLanguage('en-GB');
    await _flutterTts.setPitch(_pitch);
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setVolume(_volume);
    await _flutterTts.speak(text);
  }
}

final ttsServiceProvider = Provider<TTSService>((ref) => TTSService());