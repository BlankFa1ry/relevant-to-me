import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'semantic_tokenizer.dart';

/// 端侧语义引擎（v0.3）：
/// 用 ONNX Runtime（Android 原生通道）跑 bge-small-zh-v1.5 量化模型，把一段中文变成 512 维语义向量。
/// 纯离线、不上传任何文本；在非 Android 环境（单测 / 桌面）会自动判定为不可用并静默降级。
class LocalSemanticEngine {
  static const MethodChannel channel = MethodChannel('dev.relevance.relevant_to_me/embedding');
  static const String modelAsset = 'assets/models/bge-small-zh-v1.5-quantized.onnx';
  static const String vocabAsset = 'assets/models/vocab.txt';
  static const String modelName = 'bge-small-zh-v1.5-q8';
  static const int dim = 512;

  WordPieceTokenizer? _tokenizer;
  bool _probed = false;
  bool _available = false;
  String _lastError = '';
  Future<bool>? _probing;

  bool get isProbed => _probed;
  bool get isAvailableSync => _available;

  /// v0.5.1：不可用时的可见原因（例如「模型加载失败：…」），供设置页展示，而不是静默降级。
  String get lastError => _lastError;

  /// 探测原生引擎是否可用并加载词表（只做一次）。
  Future<bool> isAvailable() {
    if (_probed) return Future.value(_available);
    return _probing ??= _probe();
  }

  Future<bool> _probe() async {
    try {
      // v0.5.1：原生侧 isReady 会真正加载 ONNX 会话并跑一次小推理探测；返回 {ready, error}
      final res = await channel.invokeMethod<Object?>('isReady');
      var ok = false;
      var err = '';
      if (res is Map) {
        ok = res['ready'] == true;
        err = (res['error'] ?? '').toString().trim();
      } else {
        ok = res == true;
      }
      if (!ok) {
        _probed = true;
        _available = false;
        _lastError = err.isEmpty ? '本地语义模型无法加载或推理探测失败' : err;
        return false;
      }
      final vocabText = await rootBundle.loadString(vocabAsset);
      _tokenizer = WordPieceTokenizer.fromVocabText(vocabText);
      _probed = true;
      _available = true;
      _lastError = '';
      return true;
    } catch (e) {
      _probed = true;
      _available = false;
      _lastError = '本地语义引擎通道不可用（仅 Android 真机支持）：${e.runtimeType}';
      return false;
    }
  }

  /// 测试注入：直接给定词表和固定向量函数。
  void debugInject(WordPieceTokenizer tokenizer, {bool available = true, Future<Float32List?> Function(String text, int maxTokens)? embed}) {
    _tokenizer = tokenizer;
    _probed = true;
    _available = available;
    _debugEmbed = embed;
  }

  Future<Float32List?> Function(String text, int maxTokens)? _debugEmbed;

  /// 把文本编码成 L2 归一化后的 512 维向量；不可用或失败时返回 null。
  Future<Float32List?> embed(String text, {int maxTokens = 160}) async {
    if (!await isAvailable()) return null;
    final clean = text.trim();
    if (clean.isEmpty) return null;
    if (_debugEmbed != null) return _debugEmbed!(clean, maxTokens);
    try {
      final ids = _tokenizer!.encode(clean, maxLen: maxTokens);
      final raw = await channel.invokeMethod<List<Object?>>('embed', {'inputIds': ids});
      if (raw == null) return null;
      final vec = raw is Float32List ? raw : Float32List.fromList(raw.map((e) => (e as num).toDouble()).toList());
      if (vec.length != dim) return null;
      return l2Normalize(vec);
    } catch (_) {
      return null;
    }
  }

  static Float32List l2Normalize(Float32List v) {
    var sum = 0.0;
    for (final x in v) {
      sum += x * x;
    }
    final norm = math.sqrt(sum);
    if (norm <= 1e-8) return v;
    final out = Float32List(v.length);
    for (var i = 0; i < v.length; i++) {
      out[i] = v[i] / norm;
    }
    return out;
  }

  static double cosine(Float32List a, Float32List b) {
    if (a.length != b.length || a.isEmpty) return 0;
    var dot = 0.0;
    var na = 0.0;
    var nb = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    if (na <= 1e-8 || nb <= 1e-8) return 0;
    return dot / (math.sqrt(na) * math.sqrt(nb));
  }

  /// 向量 ↔ BLOB 编解码（小端 float32）
  static Uint8List encodeVector(Float32List v) {
    final bytes = ByteData(v.length * 4);
    for (var i = 0; i < v.length; i++) {
      bytes.setFloat32(i * 4, v[i], Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  static Float32List decodeVector(Uint8List blob) {
    final bd = ByteData.sublistView(blob);
    final n = blob.lengthInBytes ~/ 4;
    final out = Float32List(n);
    for (var i = 0; i < n; i++) {
      out[i] = bd.getFloat32(i * 4, Endian.little);
    }
    return out;
  }
}