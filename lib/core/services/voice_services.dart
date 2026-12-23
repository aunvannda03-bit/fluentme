import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models.dart';
import 'backend.dart';

final ttsProvider = Provider<TtsService>((ref) {
  final s = TtsService();
  ref.onDispose(s.stop);
  return s;
});
final speechProvider = Provider<SpeechService>((ref) => SpeechService());

/// "smooth" (default) or "fast": which speech models the natural voice uses.
String voiceStyle(AppData d) => d.drafts['voice.style'] == 'fast' ? 'fast' : 'smooth';

final naturalVoiceProvider = Provider<NaturalVoice>((ref) {
  final v = NaturalVoice();
  ref.onDispose(v.dispose);
  return v;
});

/// The learner's voice choice: 'female' or 'male' natural AI voice, or
/// 'device' for the phone's own text-to-speech.
String voiceMode(AppData d) => switch (d.drafts['voice.mode']) { 'male' => 'male', 'device' => 'device', _ => 'female' };

/// Natural, slower AI voices (Gemini speech via the ai-voice function).
/// Falls back to the phone's voice when it returns false.
class NaturalVoice {
  final AudioPlayer _player = AudioPlayer();
  final Map<String, String> _cache = {};
  Completer<void>? _stopped;

  /// Why the last attempt fell back to the phone voice (null if it worked).
  String? lastError;

  /// Whether the problem alert was shown in this app session (shown once).
  bool alerted = false;

  /// Splits text into short parts: the first is one sentence so playback
  /// starts quickly; later parts are up to ~220 characters.
  static List<String> splitForSpeech(String text) {
    // A long first sentence is cut at a comma so the first sound comes sooner.
    final sentences = RegExp(r'[^.!?…]+[.!?…]+["”’)]*\s*|[^.!?…]+$').allMatches(text).map((m) => m.group(0)!.trim()).where((x) => x.isNotEmpty).toList();
    if (sentences.isEmpty) return [text];
    final head = sentences.first;
    final cut = head.length > 90 ? head.indexOf(RegExp(r'[,;:—] '), 25) : -1;
    final parts = cut > 0 && cut < head.length - 20 ? [head.substring(0, cut + 1), head.substring(cut + 2)] : <String>[head];
    var cur = '';
    for (final x in sentences.skip(1)) {
      if (cur.isNotEmpty && cur.length + x.length > 400) {
        parts.add(cur);
        cur = x;
      } else {
        cur = cur.isEmpty ? x : '$cur $x';
      }
    }
    if (cur.isNotEmpty) parts.add(cur);
    return parts;
  }

  /// Quickest speech model (for live conversation) or the smoothest sound.
  bool fast = false;

  Future<String?> _fetch(String part, bool male, bool first, String? voice) async {
    final key = 'v6${fast ? 'x' : 's'}${voice ?? (male ? 'm' : 'f')}${part.hashCode}';
    final cached = _cache[key];
    if (cached != null) return cached;
    final res = await Supabase.instance.client.functions
        .invoke('ai-voice', body: {'text': part, 'voice': voice ?? (male ? 'male' : 'female'), 'first': first, 'fast': fast})
        .timeout(const Duration(seconds: 40));
    final data = res.data;
    if (data is! Map || data['audio'] is! String) {
      lastError = 'no audio returned';
      return null;
    }
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/fm_voice_$key.wav');
    await f.writeAsBytes(base64Decode(data['audio'] as String));
    _cache[key] = f.path;
    if (_cache.length > 60) _cache.remove(_cache.keys.first);
    return f.path;
  }

  /// [voice] picks a named voice (e.g. "Puck") for scenes with several speakers.
  Future<bool> speak(String text, {required bool male, double speed = 1.0, String? voice}) async {
    final t = text.trim();
    if (t.isEmpty) return true;
    if (!Backend.signedIn) {
      lastError = 'sign in to use natural voices';
      return false;
    }
    if (t.length > 1500) {
      lastError = 'text too long';
      return false;
    }
    lastError = null;
    await stop();
    final stopped = _stopped = Completer<void>();
    final parts = splitForSpeech(t);
    // Ask for every part at once. Parts are queued in one gapless playlist,
    // so there is no pause or click between them.
    final pending = [for (final (i, p) in parts.indexed) _fetch(p, male, i == 0, voice)];
    for (final f in pending) {
      f.ignore();
    }
    Future<String?> part(int i) async {
      try {
        return await pending[i];
      } on FunctionException catch (e) {
        final d = e.details;
        final err = d is Map ? d['error'] : null;
        lastError = '${err is Map && err['message'] is String ? err['message'] as String : 'server error'} (HTTP ${e.status})';
      } on TimeoutException {
        lastError = 'the natural voice took longer than 40 seconds';
      } catch (e) {
        lastError = 'network error (${e.runtimeType})';
      }
      return null;
    }

    final first = await part(0);
    if (stopped.isCompleted) return true;
    if (first == null) return false; // let the caller use the phone voice
    var queued = 1;
    final allQueued = Completer<void>();
    try {
      await _player.setAudioSources([AudioSource.file(first)]);
      // Speed 1.0 keeps the voice untouched; time-stretching adds artefacts.
      await _player.setSpeed((speed - 1).abs() < 0.05 ? 1.0 : speed.clamp(0.7, 1.2));
      unawaited(_player.play());
    } catch (_) {
      lastError = 'playback failed';
      return false;
    }
    unawaited(() async {
      try {
        for (var i = 1; i < pending.length; i++) {
          final p = await part(i);
          if (p == null || stopped.isCompleted) break;
          await _player.addAudioSource(AudioSource.file(p));
          queued++;
          // If playback already reached the end while this part was loading, go on.
          if (_player.processingState == ProcessingState.completed) {
            await _player.seek(Duration.zero, index: queued - 1);
            unawaited(_player.play());
          }
        }
      } catch (_) {
        // Keep what has played.
      } finally {
        allQueued.complete();
      }
    }());
    final deadline = DateTime.now().add(const Duration(minutes: 3));
    while (!stopped.isCompleted && DateTime.now().isBefore(deadline)) {
      await Future.any([_player.processingStateStream.firstWhere((s) => s == ProcessingState.completed), stopped.future]);
      if (stopped.isCompleted) break;
      if (allQueued.isCompleted && (_player.currentIndex ?? 0) >= queued - 1) break;
      // Finished early: wait for the next part to be queued and playing.
      await Future.any([
        allQueued.future,
        _player.processingStateStream.firstWhere((s) => s != ProcessingState.completed),
        stopped.future,
      ]).timeout(const Duration(seconds: 45), onTimeout: () {});
      if (allQueued.isCompleted && _player.processingState == ProcessingState.completed && (_player.currentIndex ?? 0) >= queued - 1) break;
    }
    return true;
  }

  Future<void> stop() async {
    final s = _stopped;
    if (s != null && !s.isCompleted) s.complete();
    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() => _player.dispose();
}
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
  List<String> _engines = const [];
  String? _engine;
  static const _google = 'com.google.android.tts';

  Future<void> _init() async {
    if (_ready) return;
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
    if (Platform.isAndroid) {
      try {
        final e = await _tts.getEngines;
        if (e is List) _engines = [for (final x in e) '$x'];
        final d = await _tts.getDefaultEngine;
        if (d is String) _engine = d;
      } catch (_) {}
    }
    _ready = true;
  }

  static List<String> _codes(Lang lang, String accent) => lang == Lang.en
      ? (accent == 'en-US' ? const ['en-US', 'en-GB'] : const ['en-GB', 'en-US'])
      : const ['zh-CN', 'cmn-CN', 'zh-Hans-CN', 'zh'];

  static bool _ok(Object? r) => r == true || r == 1 || r == '1';

  /// Sets the first available voice for [lang]. Many phones (for example
  /// Samsung) use a default engine without Mandarin, so this switches to
  /// Google's speech engine when it is installed and has the language.
  Future<bool> _setLanguage(Lang lang, String accent) => _setCodes(_codes(lang, accent));

  String? _code;

  Future<bool> _setCodes(List<String> codes) async {
    Future<bool> tryCodes() async {
      for (final c in codes) {
        try {
          if (_ok(await _tts.isLanguageAvailable(c)) && _ok(await _tts.setLanguage(c))) {
            _code = c;
            return true;
          }
        } catch (_) {}
      }
      return false;
    }

    if (await tryCodes()) return true;
    if (_engines.contains(_google) && _engine != _google) {
      try {
        await _tts.setEngine(_google);
        _engine = _google;
        // The engine needs a moment to bind before it reports languages.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (await tryCodes()) return true;
      } catch (_) {}
    }
    return false;
  }

  /// Whether the device has a voice for this language.
  Future<bool> available(Lang lang) async {
    await _init();
    return _setLanguage(lang, 'en-GB');
  }

  /// Speaks [text]. Returns false when no voice for the language is installed.
  Future<bool> speak(String text, Lang lang, {double rate = 1.0, String accent = 'en-GB'}) async {
    if (text.trim().isEmpty) return true;
    try {
      await _init();
      await _tts.stop();
      if (!await _setLanguage(lang, accent)) return false;
      // flutter_tts on Android uses 0.0–1.0 where 0.5 is normal speed.
      final base = lang == Lang.zh ? 0.4 : 0.43;
      await _tts.setSpeechRate((base * rate).clamp(0.2, 0.9));
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Name fragments of Google voices, used to choose a male or female voice.
  static const _maleHints = ['gbb', 'gbd', 'iol', 'iom', 'tpd', 'rjs', 'male'];
  static const _femaleHints = ['gba', 'gbc', 'gbg', 'iob', 'iog', 'tpc', 'tpf', 'sfg', 'female'];

  /// Speaks as a male or female character (AI friend). [locale] is en-GB,
  /// en-US or km-KH. Returns false when no voice for the language exists.
  Future<bool> speakAs(String text, {required String locale, required bool male, double rate = 1.0}) async {
    if (text.trim().isEmpty) return true;
    try {
      await _init();
      await _tts.stop();
      final codes = locale.startsWith('km') ? const ['km-KH', 'km'] : (locale == 'en-US' ? const ['en-US', 'en-GB'] : const ['en-GB', 'en-US']);
      if (!await _setCodes(codes)) return false;
      var found = false;
      try {
        final voices = await _tts.getVoices;
        if (voices is List) {
          final code = (_code ?? codes.first).toLowerCase();
          final same = [
            for (final v in voices)
              if (v is Map && '${v['locale']}'.toLowerCase().replaceAll('_', '-') == code) v,
          ];
          final hints = male ? _maleHints : _femaleHints;
          final pick = same.where((v) => hints.any((h) => '${v['name']}'.toLowerCase().contains(h))).firstOrNull;
          if (pick != null) {
            await _tts.setVoice({'name': '${pick['name']}', 'locale': '${pick['locale']}'});
            found = true;
          }
        }
      } catch (_) {}
      await _tts.setPitch(male ? (found ? 0.95 : 0.8) : (found ? 1.05 : 1.2));
      await _tts.setSpeechRate((0.43 * rate).clamp(0.2, 0.9));
      await _tts.speak(text);
      await _tts.setPitch(1.0);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Reads a dialogue line by line, using a different pitch for speaker B so
  /// the two voices are easy to tell apart.
  Future<bool> speakDialogue(List<(String speaker, String text)> lines, Lang lang,
      {double rate = 1.0, String accent = 'en-GB', bool Function()? cancelled}) async {
    try {
      for (final (speaker, text) in lines) {
        if (cancelled?.call() ?? false) return true;
        await _tts.setPitch(speaker == 'B' ? 1.25 : 0.92);
        if (!await speak(text, lang, rate: rate, accent: accent)) return false;
      }
      return true;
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
      {String initialText = '', String accent = 'en-GB', void Function(bool listening)? onListening, String? localeId}) async {
    if (!await init()) return false;
    await _stt.cancel();
    _session++;
    _active = true;
    _committed = initialText.trim();
    _partial = '';
    _locale = localeId ?? localeFor(lang, accent);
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
