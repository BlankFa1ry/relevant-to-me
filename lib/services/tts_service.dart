import 'package:flutter/services.dart';

/// 系统 TTS 朗读（v0.3）：调用 Android 自带 TextToSpeech 引擎，朗读文章正文。
/// 不依赖第三方 SDK；非 Android 环境（单测/桌面）会自动静默失败。
class TtsService {
  static const MethodChannel channel = MethodChannel('dev.relevance.relevant_to_me/tts');

  /// 开始朗读（长文已由原生侧自动分块排队）。返回是否成功发起。
  Future<bool> speak(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return false;
    try {
      final ok = await channel.invokeMethod<bool>('speak', {'text': clean});
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await channel.invokeMethod('stop');
    } catch (_) {
      // 忽略
    }
  }

  Future<bool> isSpeaking() async {
    try {
      return await channel.invokeMethod<bool>('isSpeaking') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 把文章正文整理成适合朗读的文本：标题 + 正文分段，去掉多余空行。
  static String articleSpeechText(String title, String? plainText) {
    final body = (plainText ?? '')
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join('\n');
    if (body.isEmpty) return '《$title》';
    return '$title。\n$body';
  }

  /// v0.5.1：把朗读文本切成句子（按 。！？!?；;\n 切，标点留在句尾），用于进度显示与当前句高亮。
  static List<String> splitSentences(String text) {
    final out = <String>[];
    final buf = StringBuffer();
    void flush() {
      final s = buf.toString().trim();
      buf.clear();
      if (s.isNotEmpty && RegExp(r'[\u4e00-\u9fa5A-Za-z0-9]').hasMatch(s)) out.add(s);
    }

    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      buf.write(ch);
      if ('。！？!?；;\n'.contains(ch)) flush();
    }
    flush();
    return out;
  }

  /// v0.5.1：按字数估算一句的朗读时长（中文约 4.5 字/秒，最短 0.9 秒），用于无原生进度回调时的句级进度。
  static Duration estimateSentenceDuration(String sentence) {
    final chars = sentence.replaceAll(RegExp(r'\s+'), '').length;
    final ms = (chars / 4.5 * 1000).round().clamp(900, 60000);
    return Duration(milliseconds: ms);
  }
}