import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../data/models.dart';

final ttsProvider = Provider<TtsService>((ref) {
  final s = TtsService();
  ref.onDispose(s.stop);
  return s;
});
final speechProvider = Provider<SpeechService>((ref) => SpeechService());
final recorderProvider = Provider<VoiceRecorder>((ref) {
  final r = VoiceRecorder();
  ref.onDispose(r.dispose);
  return r;
});

/// Text-to-speech using the phone's own voices: British English (en-GB) and
/// Mandarin (zh-CN). Works offline once the voices are installed.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
    _ready = true;
  }

  /// Whether the device has a voice for this language.
  Future<bool> available(Lang lang) async {
    try {
      final r = await _tts.isLanguageAvailable(lang == Lang.en ? 'en-GB' : 'zh-CN');
      return r == true || r == 1;
    } catch (_) {
      return false;
    }
  }

  Future<void> speak(String text, Lang lang, {double rate = 1.0, String accent = 'en-GB'}) async {
    if (text.trim().isEmpty) return;
    try {
      await _init();
      await _tts.stop();
      await _tts.setLanguage(lang == Lang.en ? (accent == 'en-US' ? 'en-US' : 'en-GB') : 'zh-CN');
      // flutter_tts on Android uses 0.0–1.0 where 0.5 is normal speed.
      final base = lang == Lang.zh ? 0.42 : 0.48;
      await _tts.setSpeechRate((base * rate).clamp(0.2, 0.9));
      await _tts.speak(text);
    } catch (_) {
      // No voice installed or engine error: the text stays on screen.
    }
  }

  /// Reads a dialogue line by line, using a different pitch for speaker B so
  /// the two voices are easy to tell apart.
  Future<void> speakDialogue(List<(String speaker, String text)> lines, Lang lang,
      {double rate = 1.0, String accent = 'en-GB', bool Function()? cancelled}) async {
    try {
      for (final (speaker, text) in lines) {
        if (cancelled?.call() ?? false) return;
        await _tts.setPitch(speaker == 'B' ? 1.25 : 0.92);
        await speak(text, lang, rate: rate, accent: accent);
      }
    } finally {
      try {
        await _tts.setPitch(1.0);
      } catch (_) {}
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

/// On-device speech recognition with continuous capture.
///
/// Android's recogniser stops after a short pause. While a session is active,
/// this service restarts it automatically and keeps everything said so far,
/// so long answers are not cut off. It returns a transcript only; it does not
/// judge pronunciation.
class SpeechService {
  final SpeechToText _stt = SpeechToText();
  bool? _available;
  String? lastError;

  bool _active = false;
  int _session = 0;
  String _committed = '';
  String _partial = '';
  String _locale = 'en_GB';
  void Function(String text)? _onText;
  void Function(bool listening)? _onListening;

  bool get isActive => _active;

  Future<bool> init() async {
    if (_available != null) return _available!;
    try {
      _available = await _stt.initialize(
        onError: (e) {
          lastError = e.errorMsg;
          _scheduleRestart();
        },
        onStatus: (status) {
          if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) _scheduleRestart();
        },
      );
    } catch (e) {
      lastError = '$e';
      _available = false;
    }
    return _available!;
  }

  static String localeFor(Lang lang, String accent) => lang == Lang.zh ? 'zh_CN' : (accent == 'en-US' ? 'en_US' : 'en_GB');

  /// Starts a continuous session. [onText] receives the full transcript of the
  /// session (initial text + everything recognised) each time it changes.
  Future<bool> start(Lang lang, void Function(String text) onText,
      {String initialText = '', String accent = 'en-GB', void Function(bool listening)? onListening}) async {
    if (!await init()) return false;
    await _stt.cancel();
    _session++;
    _active = true;
    _committed = initialText.trim();
    _partial = '';
    _locale = localeFor(lang, accent);
    _onText = onText;
    _onListening = onListening;
    return _listen(_session);
  }

  String get _text => [_committed, _partial].where((x) => x.isNotEmpty).join(' ');

  Future<bool> _listen(int session) async {
    if (!_active || session != _session) return false;
    try {
      await _stt.listen(
        onResult: (r) {
          if (!_active || session != _session) return;
          if (r.finalResult) {
            _committed = [_committed, r.recognizedWords.trim()].where((x) => x.isNotEmpty).join(' ');
            _partial = '';
          } else {
            _partial = r.recognizedWords.trim();
          }
          _onText?.call(_text);
        },
        listenOptions: SpeechListenOptions(
          localeId: _locale,
          partialResults: true,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(minutes: 5),
          pauseFor: const Duration(seconds: 8),
          cancelOnError: false,
        ),
      );
      _onListening?.call(true);
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  void _scheduleRestart() {
    if (!_active) return;
    final session = _session;
    // Keep any half-finished phrase before restarting.
    if (_partial.isNotEmpty) {
      _committed = _text;
      _partial = '';
    }
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (_active && session == _session && !_stt.isListening) _listen(session);
    });
  }

  /// Ends the session and returns the final transcript.
  Future<String> stop() async {
    final wasActive = _active;
    _active = false;
    _session++;
    try {
      await _stt.stop();
    } catch (_) {}
    final text = _text;
    _committed = '';
    _partial = '';
    if (wasActive) _onListening?.call(false);
    _onText = null;
    _onListening = null;
    return text;
  }
}

/// Records the learner's voice so they can compare it with the model audio.
class VoiceRecorder {
  final AudioRecorder _rec = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  String? lastPath;

  Future<bool> start() async {
    try {
      if (!await _rec.hasPermission()) return false;
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}${Platform.pathSeparator}fluentme_take.m4a';
      await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> stop() async {
    try {
      lastPath = await _rec.stop();
    } catch (_) {
      lastPath = null;
    }
    return lastPath;
  }

  Future<void> playLast() async {
    final p = lastPath;
    if (p == null) return;
    try {
      await _player.setFilePath(p);
      await _player.play();
    } catch (_) {}
  }

  void dispose() {
    unawaited(_rec.dispose());
    unawaited(_player.dispose());
  }
}
