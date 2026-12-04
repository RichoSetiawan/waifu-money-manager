import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import 'tts_model_store.dart';

class TtsAudio {
  const TtsAudio(this.samples, this.sampleRate);
  final Float32List samples;
  final int sampleRate;
}

abstract interface class TtsEngine {
  /// [lang] selects the language for multilingual models (ignored by
  /// single-language VITS models).
  Future<TtsAudio> synthesize(TtsModelInfo model, String text,
      {int speakerId = 0, double speed = 1, String? lang, int steps = 5});

  /// Number of speakers the loaded model really has.
  Future<int> numSpeakers(TtsModelInfo model);
  Future<void> dispose();
}

/// sherpa-onnx in a dedicated worker isolate (TDD §13: no heavy work on
/// the UI isolate). The model (~60–100 MB RAM) is loaded on first use and
/// the worker is shut down after [idleTimeout] to give the memory back.
class SherpaTtsEngine implements TtsEngine {
  SherpaTtsEngine({this.idleTimeout = const Duration(minutes: 2), this.numThreads = 2, this.nativeLibDir});

  final Duration idleTimeout;
  final int numThreads;

  /// Folder with `onnxruntime.dll` to preload on Windows (tests/CLI).
  /// In a built app the DLLs sit next to the executable.
  final String? nativeLibDir;

  Isolate? _isolate;
  SendPort? _send;
  ReceivePort? _receive;
  String? _loadedModelId;
  Timer? _idle;
  var _nextId = 0;
  final _pending = <int, Completer<Object?>>{};
  Future<void>? _starting;

  bool get isRunning => _isolate != null;

  Future<void> _queue = Future.value();

  /// Requests are serialised: one native engine, one job at a time.
  @override
  Future<TtsAudio> synthesize(TtsModelInfo model, String text,
      {int speakerId = 0, double speed = 1, String? lang, int steps = 5}) {
    return _serial(() async {
      await _load(model);
      final r = await _call({
        'cmd': 'synth',
        'text': text,
        'sid': speakerId,
        'speed': speed,
        'lang': ?lang,
        'steps': steps,
      }) as Map;
      final samples = (r['samples'] as TransferableTypedData).materialize().asFloat32List();
      return TtsAudio(samples, r['rate'] as int);
    });
  }

  @override
  Future<int> numSpeakers(TtsModelInfo model) => _serial(() async {
        await _load(model);
        return await _call({'cmd': 'speakers'}) as int;
      });

  Future<T> _serial<T>(Future<T> Function() body) {
    final job = _queue.then((_) async {
      _idle?.cancel();
      try {
        return await body();
      } finally {
        _idle = Timer(idleTimeout, () => unawaited(dispose()));
      }
    });
    _queue = job.then((_) {}, onError: (_) {});
    return job;
  }

  Future<void> _load(TtsModelInfo model) async {
    await _ensureStarted();
    final key = '${model.id}@${model.dir}';
    if (_loadedModelId != key) {
      await _call({'cmd': 'load', 'model': model.toJson(), 'dir': model.dir, 'threads': numThreads});
      _loadedModelId = key;
    }
  }

  Future<void> _ensureStarted() {
    if (_send != null) return Future.value();
    return _starting ??= () async {
      final receive = ReceivePort();
      final ready = Completer<SendPort>();
      receive.listen((msg) {
        if (msg is SendPort) {
          ready.complete(msg);
        } else if (msg is Map) {
          final c = _pending.remove(msg['id']);
          if (c == null) return;
          msg['error'] != null ? c.completeError(StateError(msg['error'] as String)) : c.complete(msg['result']);
        }
      });
      _receive = receive;
      _isolate = await Isolate.spawn(_worker, [receive.sendPort, nativeLibDir], debugName: 'tts');
      _send = await ready.future;
      _starting = null;
    }();
  }

  Future<Object?> _call(Map<String, Object?> msg) {
    final id = _nextId++;
    final c = Completer<Object?>();
    _pending[id] = c;
    _send!.send({...msg, 'id': id});
    return c.future.timeout(const Duration(seconds: 60));
  }

  @override
  Future<void> dispose() async {
    _idle?.cancel();
    final send = _send;
    _send = null;
    _loadedModelId = null;
    if (send != null) {
      // Let the worker free native memory before it exits.
      final c = Completer<Object?>();
      final id = _nextId++;
      _pending[id] = c;
      send.send({'cmd': 'free', 'id': id});
      try {
        await c.future.timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _isolate = null;
    _receive?.close();
    _receive = null;
    for (final c in _pending.values) {
      if (!c.isCompleted) c.completeError(StateError('tts stopped'));
    }
    _pending.clear();
  }

  // ---------------------------------------------------------------- worker

  static void _worker(List<Object?> args) {
    final main = args[0] as SendPort;
    final libDir = args[1] as String?;
    final port = ReceivePort();
    main.send(port.sendPort);
    so.OfflineTts? tts;
    var initialized = false;

    port.listen((raw) {
      final msg = raw as Map;
      final id = msg['id'];
      try {
        switch (msg['cmd']) {
          case 'load':
            if (!initialized) {
              _preloadOnnxRuntime(libDir);
              so.initBindings(libDir);
              initialized = true;
            }
            tts?.free();
            final info = TtsModelInfo.fromJson((msg['model'] as Map).cast<String, Object?>(), msg['dir'] as String);
            final threads = msg['threads'] as int;
            tts = so.OfflineTts(so.OfflineTtsConfig(
              model: info.isSupertonic
                  ? so.OfflineTtsModelConfig(
                      supertonic: so.OfflineTtsSupertonicModelConfig(
                        durationPredictor: info.files['duration_predictor']!,
                        textEncoder: info.files['text_encoder']!,
                        vectorEstimator: info.files['vector_estimator']!,
                        vocoder: info.files['vocoder']!,
                        ttsJson: info.files['tts_json']!,
                        unicodeIndexer: info.files['unicode_indexer']!,
                        voiceStyle: info.files['voice_style']!,
                      ),
                      numThreads: threads,
                    )
                  : so.OfflineTtsModelConfig(
                      vits: so.OfflineTtsVitsModelConfig(
                        model: info.modelFile,
                        tokens: info.tokensFile,
                        dataDir: info.dataDir ?? '',
                        lexicon: info.lexiconFile ?? '',
                      ),
                      numThreads: threads,
                    ),
            ));
            main.send({'id': id, 'result': true});
          case 'synth':
            final engine = tts;
            if (engine == null) throw StateError('model not loaded');
            final lang = msg['lang'] as String?;
            final audio = engine.generateWithConfig(
              text: msg['text'] as String,
              config: so.OfflineTtsGenerationConfig(
                sid: msg['sid'] as int,
                speed: (msg['speed'] as num).toDouble(),
                numSteps: msg['steps'] as int,
                extra: {'lang': ?lang},
              ),
            );
            if (audio.samples.isEmpty || audio.sampleRate <= 0) throw StateError('empty audio');
            main.send({
              'id': id,
              'result': {
                'samples': TransferableTypedData.fromList([audio.samples]),
                'rate': audio.sampleRate,
              },
            });
          case 'speakers':
            main.send({'id': id, 'result': tts?.numSpeakers ?? 0});
          case 'free':
            tts?.free();
            tts = null;
            main.send({'id': id, 'result': true});
        }
      } catch (e) {
        // Error type only: never echo the text back into logs.
        main.send({'id': id, 'error': e.runtimeType.toString()});
      }
    });
  }

  /// Windows 11 ships an older `onnxruntime.dll` in System32 (Windows ML).
  /// Load ours by full path first so sherpa-onnx binds to the right one.
  static void _preloadOnnxRuntime(String? libDir) {
    if (!Platform.isWindows) return;
    final dirs = [?libDir, File(Platform.resolvedExecutable).parent.path];
    for (final d in dirs) {
      final f = File(p.join(d, 'onnxruntime.dll'));
      if (f.existsSync()) {
        DynamicLibrary.open(f.path);
        return;
      }
    }
  }
}
