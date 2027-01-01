import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// AI 通道错误分类（§6.3）
enum AiErrorKind { timeout, unauthorized, quota, rateLimit, server, network, badResponse, notConfigured }

extension AiErrorKindX on AiErrorKind {
  String get label {
    switch (this) {
      case AiErrorKind.timeout:
        return '请求超时';
      case AiErrorKind.unauthorized:
        return '401 · API Key 无效或无权限';
      case AiErrorKind.quota:
        return '配额不足 / 余额用完';
      case AiErrorKind.rateLimit:
        return '触发限流（429）';
      case AiErrorKind.server:
        return 'AI 服务端错误（5xx）';
      case AiErrorKind.network:
        return '网络不可达';
      case AiErrorKind.badResponse:
        return '接口返回异常或端点不匹配';
      case AiErrorKind.notConfigured:
        return '尚未配置 AI 服务';
    }
  }
}

class AiException implements Exception {
  final AiErrorKind kind;
  final int? statusCode;
  final String message;

  const AiException(this.kind, this.message, {this.statusCode});

  @override
  String toString() => '${kind.label}：$message';
}

class AiEndpointConfig {
  final String baseUrl;
  final String apiKey;
  final String model;
  final double temperature;
  final int timeoutMs;

  const AiEndpointConfig({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    this.temperature = 0.3,
    this.timeoutMs = 15000,
  });

  /// 清理用户粘贴时常带进来的空白、零宽字符与结尾斜杠。
  static String cleanBase(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '');
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  /// 依次尝试的候选端点：
  /// 1) 用户填写的地址（若已以 /chat/completions 结尾则原样使用，否则补 /chat/completions）
  /// 2) 若地址缺少版本段（/v1、/v4 等），再补一个 `/v1/chat/completions` 兜底
  List<Uri> get candidateUris {
    final base = cleanBase(baseUrl);
    final out = <Uri>[];
    if (base.isEmpty) return out;
    if (base.endsWith('/chat/completions')) {
      final u = Uri.tryParse(base);
      if (u != null) out.add(u);
      return out;
    }
    final primary = Uri.tryParse('$base/chat/completions');
    if (primary != null) out.add(primary);
    final path = Uri.tryParse(base)?.path ?? '';
    if (!RegExp(r'/v\d+(\.\d+)?$').hasMatch(path)) {
      final alt = Uri.tryParse('$base/v1/chat/completions');
      if (alt != null && !out.contains(alt)) out.add(alt);
    }
    return out;
  }

  Uri get chatCompletionsUri {
    final list = candidateUris;
    return list.isNotEmpty ? list.first : Uri.parse('$baseUrl/chat/completions');
  }
}

class AiResponse {
  final String content;
  final int tokensIn;
  final int tokensOut;

  /// true 表示模型没有返回正文，[content] 是思维链（reasoning_content）兜底。
  final bool fromReasoning;

  const AiResponse(this.content, this.tokensIn, this.tokensOut, {this.fromReasoning = false});
}

class AiTestResult {
  final bool ok;
  final AiErrorKind? error;
  final String message;
  final int latencyMs;

  const AiTestResult({required this.ok, this.error, required this.message, required this.latencyMs});
}

class AiChatMessage {
  final String role;
  final String content;

  /// v0.6.1 G1：在稳定前缀上标记 prompt caching（仅部分兼容端点支持）
  final bool cacheControl;
  const AiChatMessage(this.role, this.content, {this.cacheControl = false});

  Map<String, dynamic> toJson({bool plain = false}) {
    if (plain || !cacheControl) return {'role': role, 'content': content};
    return {
      'role': role,
      'content': [
        {'type': 'text', 'text': content, 'cache_control': {'type': 'ephemeral'}},
      ],
    };
  }
}

/// 是否对当前端点启用显式 cache_control 标记：只有明确兼容 Anthropic 风格 cache_control 的端点才打开；
/// 其它服务商（OpenAI / DeepSeek / 通义等自动前缀缓存）保持普通字符串内容，不报错。
bool supportsPromptCacheControl(AiEndpointConfig cfg) {
  final b = cfg.baseUrl.toLowerCase();
  final m = cfg.model.toLowerCase();
  return b.contains('anthropic') || b.contains('openrouter') || m.contains('claude') || m.startsWith('anthropic');
}

/// OpenAI Compatible Chat Completions 客户端。
/// 只与用户配置的端点通信；不记录、不上传任何额外数据。
///
/// v0.5 兼容性加固（解决真机上「Key 明明可用却提示端点错误 / 模型返回空内容」）：
/// - 连接测试不再用 max_tokens=4：推理模型（deepseek-reasoner / Qwen3 / GLM-4.5 / Kimi K2 等）
///   会把 4 个 token 全花在思维链上，正文为空 → 被误判成「模型返回了空内容」；现在测试用 64 token，
///   且只要模型正常应答（choices 有返回）就算连通。
/// - 兼容 content 为数组（多段文本）、reasoning_content / delta / text 等返回形态；
/// - 兼容服务端把 JSON 以 text/plain 返回、或误用 SSE 流式返回；
/// - Base URL 漏写 /v1 或带多余斜杠 / 零宽字符时自动纠正并尝试备用路径；
/// - 部分模型拒绝 temperature / max_tokens 参数时自动去掉这些参数重试一次；
/// - 404 / 405 时先尝试备用端点，仍失败才报错，并在错误里附带服务端原文。
class AiClient {
  final Dio dio;

  AiClient({Dio? dio}) : dio = dio ?? Dio();

  Future<AiResponse> chat(
    AiEndpointConfig cfg,
    List<AiChatMessage> messages, {
    int? maxTokens,
    double? temperature,
    CancelToken? cancelToken,
    bool allowEmptyContent = false,
  }) async {
    if (cfg.apiKey.trim().isEmpty) {
      throw const AiException(AiErrorKind.notConfigured, '未填写 API Key');
    }
    final uris = cfg.candidateUris;
    if (uris.isEmpty) {
      throw const AiException(AiErrorKind.badResponse, 'Base URL 为空');
    }
    AiException? lastErr;
    for (var i = 0; i < uris.length; i++) {
      try {
        return await _postChat(
          cfg,
          uris[i],
          messages,
          maxTokens: maxTokens,
          temperature: temperature,
          cancelToken: cancelToken,
          allowEmptyContent: allowEmptyContent,
        );
      } on AiException catch (e) {
        lastErr = e;
        final hasNext = i < uris.length - 1;
        final endpointLikeFailure =
            e.kind == AiErrorKind.badResponse && (e.statusCode == 404 || e.statusCode == 405 || e.statusCode == null);
        if (hasNext && endpointLikeFailure) continue;
        rethrow;
      }
    }
    throw lastErr ?? const AiException(AiErrorKind.badResponse, '没有可用的端点地址');
  }

  Future<AiResponse> _postChat(
    AiEndpointConfig cfg,
    Uri uri,
    List<AiChatMessage> msgs, {
    int? maxTokens,
    double? temperature,
    CancelToken? cancelToken,
    bool allowEmptyContent = false,
  }) async {
    var body = <String, dynamic>{
      'model': cfg.model.trim(),
      'messages': msgs.map((m) => m.toJson()).toList(),
      'temperature': temperature ?? cfg.temperature,
      'stream': false,
    };
    if (maxTokens != null) body['max_tokens'] = maxTokens;

    var res = await _send(cfg, uri, body, cancelToken: cancelToken);
    var status = res.statusCode ?? 0;
    final hasCacheControl = msgs.any((m) => m.cacheControl);

    // v0.6.1 G1：端点不认识 cache_control 时自动关闭该标记重试一次，不把错误暴露给用户
    if ((status == 400 || status == 422) && hasCacheControl) {
      body = {
        ...body,
        'messages': msgs.map((m) => m.toJson(plain: true)).toList(),
      };
      res = await _send(cfg, uri, body, cancelToken: cancelToken);
      status = res.statusCode ?? 0;
    }

    // 某些模型（如 Kimi K2、o 系列）只接受默认温度，或拒绝 max_tokens：去掉可选参数重试一次。
    if (status == 400) {
      final raw = _rawText(res.data);
      final lower = raw.toLowerCase();
      final paramIssue = lower.contains('temperature') ||
          lower.contains('max_tokens') ||
          lower.contains('max_completion_tokens') ||
          lower.contains('unsupported parameter') ||
          lower.contains('unknown parameter') ||
          lower.contains('invalid parameter');
      if (paramIssue) {
        final minimal = <String, dynamic>{
          'model': cfg.model.trim(),
          'messages': msgs.map((m) => m.toJson(plain: true)).toList(),
          'stream': false,
        };
        res = await _send(cfg, uri, minimal, cancelToken: cancelToken);
        status = res.statusCode ?? 0;
      }
    }

    var data = res.data;
    if (data is String) {
      final s = data.trim();
      if (s.startsWith('data:') || s.contains('\ndata:')) {
        // 服务端无视 stream:false 仍返回 SSE：取最后一个有效 data 行。
        data = _parseSse(s);
      } else {
        try {
          data = jsonDecode(s);
        } catch (_) {
          // 保留原文，下面按非 JSON 对象报错
        }
      }
    }

    if (status < 200 || status >= 300) {
      throw _mapStatus(status, data ?? res.data);
    }

    if (data is! Map) {
      final preview = _short(_rawText(data ?? res.data));
      throw AiException(
        AiErrorKind.badResponse,
        '响应不是 JSON 对象${preview.isEmpty ? '' : '：$preview'}（请检查 Base URL 是否为 OpenAI 兼容接口）',
      );
    }
    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) {
      final msg = _extractError(data);
      throw AiException(
        AiErrorKind.badResponse,
        msg.isEmpty ? '响应里没有 choices 字段（返回：${_short(_rawText(data))}）' : msg,
      );
    }
    final first = choices.first;
    String content = '';
    String reasoning = '';
    String finishReason = '';
    if (first is Map) {
      finishReason = (first['finish_reason'] ?? '').toString();
      final msg = first['message'];
      if (msg is Map) {
        content = _contentToText(msg['content']);
        reasoning = _contentToText(msg['reasoning_content'] ?? msg['reasoning']);
      }
      if (content.isEmpty && msg is! Map) {
        content = _contentToText(first['delta'] is Map ? (first['delta'] as Map)['content'] : null);
      }
      if (content.isEmpty && first['delta'] is Map) {
        content = _contentToText((first['delta'] as Map)['content']);
        reasoning = reasoning.isEmpty ? _contentToText((first['delta'] as Map)['reasoning_content']) : reasoning;
      }
      if (content.isEmpty && first['text'] != null) {
        content = _contentToText(first['text']);
      }
    }
    final usage = data['usage'];
    var tin = 0;
    var tout = 0;
    if (usage is Map) {
      tin = int.tryParse('${usage['prompt_tokens'] ?? 0}') ?? 0;
      tout = int.tryParse('${usage['completion_tokens'] ?? 0}') ?? 0;
    }
    var text = content.trim();
    var fromReasoning = false;
    if (text.isEmpty && reasoning.trim().isNotEmpty) {
      // 推理模型把额度用在思维链上：正文优先，正文为空时退回思维链内容（总比误报空内容强）。
      text = reasoning.trim();
      fromReasoning = true;
    }
    if (text.isEmpty) {
      if (allowEmptyContent) {
        // 连接测试场景：模型正常返回了 choices，说明地址 / Key / 模型都对；空正文不算失败。
        return AiResponse('', tin, tout);
      }
      final hint = finishReason == 'length' ? '（finish_reason=length，输出额度被用完，请换用非推理模型或调大额度）' : '';
      throw AiException(AiErrorKind.badResponse, '模型返回了空内容$hint${finishReason.isEmpty ? '' : '，finish_reason=$finishReason'}');
    }
    return AiResponse(text, tin, tout, fromReasoning: fromReasoning);
  }

  Future<Response<dynamic>> _send(
    AiEndpointConfig cfg,
    Uri uri,
    Map<String, dynamic> body, {
    CancelToken? cancelToken,
  }) async {
    final timeout = Duration(milliseconds: cfg.timeoutMs.clamp(1000, 120000));
    try {
      return await dio.postUri<dynamic>(
        uri,
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer ${cfg.apiKey.trim()}',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          responseType: ResponseType.plain,
          sendTimeout: timeout,
          receiveTimeout: timeout,
          validateStatus: (_) => true,
        ),
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on SocketException catch (e) {
      throw AiException(AiErrorKind.network, e.message);
    } on TimeoutException {
      throw const AiException(AiErrorKind.timeout, '请求超时');
    } on HandshakeException catch (e) {
      throw AiException(AiErrorKind.network, 'TLS 握手失败：${e.message}');
    }
  }

  /// 连接测试：只发送一个极小的探测请求，不携带任何用户内容。
  /// 成功的标准是「端点返回了合法的 choices」——即使模型是推理模型、正文暂时为空。
  Future<AiTestResult> test(AiEndpointConfig cfg) async {
    final sw = Stopwatch()..start();
    try {
      final r = await chat(
        cfg,
        const [AiChatMessage('user', '请只回复两个字母：OK')],
        maxTokens: 64,
        temperature: 0,
        allowEmptyContent: true,
      );
      sw.stop();
      // v0.5.1：区分三种成功形态——真正回复了正文 / 正文为空 / 只回了思维链。
      // 两者都算连通（推理模型常见），但文案不能假装模型回复了「思考中...」。
      final reply = r.content.trim();
      final String detail;
      if (reply.isEmpty) {
        detail = '模型已应答（正文为空属正常，如推理模型）';
      } else if (r.fromReasoning) {
        detail = '模型已应答（只返回了思维链、正文为空，属正常，如推理模型）';
      } else {
        detail = '回复「${_short(reply)}」';
      }
      return AiTestResult(
        ok: true,
        message: '$detail · ${cfg.model.trim()} · ${sw.elapsedMilliseconds} ms',
        latencyMs: sw.elapsedMilliseconds,
      );
    } on AiException catch (e) {
      sw.stop();
      final hint = _hintFor(e);
      return AiTestResult(
        ok: false,
        error: e.kind,
        message: '${e.kind.label}${e.message.isEmpty ? '' : ' · ${e.message}'}${hint.isEmpty ? '' : '\n$hint'}',
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      return AiTestResult(
        ok: false,
        error: AiErrorKind.badResponse,
        message: '测试失败：$e',
        latencyMs: sw.elapsedMilliseconds,
      );
    }
  }

  String _hintFor(AiException e) {
    switch (e.kind) {
      case AiErrorKind.unauthorized:
        return '排查：确认 Key 没多输空格、复制完整；该 Key 是否开通了当前模型；部分服务商要求 Base URL 带 /v1 或 /v4。';
      case AiErrorKind.badResponse:
        return '排查：Base URL 一般填到 /v1 或 /v4 为止（不用自己加 /chat/completions）；确认模型名与服务商一致。';
      case AiErrorKind.timeout:
        return '排查：网络无法直达该服务商，可尝试切换网络或改用国内可直连的服务商（DeepSeek / 通义 / 智谱 / Kimi / 硅基流动）。';
      case AiErrorKind.network:
        return '排查：检查网络、是否开了代理/VPN，或换一个服务商试试。';
      case AiErrorKind.quota:
        return '排查：账户余额不足或该模型需要单独开通。';
      case AiErrorKind.rateLimit:
        return '排查：稍等片刻再试。';
      case AiErrorKind.server:
        return '排查：服务商侧临时故障，稍后再试。';
      case AiErrorKind.notConfigured:
        return '请先填写 API Key。';
    }
  }

  /// 把各种形态的 content 统一成纯文本：
  /// - String
  /// - List（[{type:text, text:...}] 或 ["..."]）
  /// - Map（{text: ...}）
  /// - null / 数字
  String _contentToText(dynamic c) {
    if (c == null) return '';
    if (c is String) return c;
    if (c is num || c is bool) return c.toString();
    if (c is List) {
      final buf = StringBuffer();
      for (final item in c) {
        if (item is String) {
          buf.write(item);
        } else if (item is Map) {
          final t = item['text'] ?? item['content'] ?? item['value'];
          if (t is String) {
            if (buf.isNotEmpty) buf.write('\n');
            buf.write(t);
          }
        }
      }
      return buf.toString();
    }
    if (c is Map) {
      final t = c['text'] ?? c['content'];
      if (t is String) return t;
    }
    return c.toString();
  }

  dynamic _parseSse(String s) {
    dynamic last;
    for (final line in const LineSplitter().convert(s)) {
      final l = line.trim();
      if (!l.startsWith('data:')) continue;
      final payload = l.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') continue;
      try {
        last = jsonDecode(payload);
      } catch (_) {}
    }
    return last;
  }

  String _rawText(dynamic data) {
    if (data == null) return '';
    if (data is String) return data;
    try {
      return jsonEncode(data);
    } catch (_) {
      return data.toString();
    }
  }

  AiException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const AiException(AiErrorKind.timeout, '超过设定时限未返回');
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        return _mapStatus(status, e.response?.data);
      case DioExceptionType.connectionError:
        return AiException(AiErrorKind.network, _short(e.message));
      case DioExceptionType.cancel:
        return const AiException(AiErrorKind.network, '请求已取消');
      case DioExceptionType.badCertificate:
        return const AiException(AiErrorKind.network, '证书校验失败');
      default:
        final err = e.error;
        if (err is SocketException) return AiException(AiErrorKind.network, _short(err.message));
        if (err is HandshakeException) return const AiException(AiErrorKind.network, 'TLS 握手失败');
        if (e.type == DioExceptionType.transformTimeout) return const AiException(AiErrorKind.timeout, '响应解析超时');
        return AiException(AiErrorKind.network, _short(e.message));
    }
  }

  AiException _mapStatus(int status, dynamic data) {
    final serverMsg = _extractError(data);
    final lower = serverMsg.toLowerCase();
    if (status == 401 || status == 403) {
      return AiException(AiErrorKind.unauthorized, serverMsg.isEmpty ? 'API Key 被拒绝' : serverMsg, statusCode: status);
    }
    if (status == 402 ||
        (status == 429 && (lower.contains('quota') || lower.contains('insufficient') || lower.contains('billing') || lower.contains('balance')))) {
      return AiException(AiErrorKind.quota, serverMsg.isEmpty ? '账户配额或余额不足' : serverMsg, statusCode: status);
    }
    if (status == 429) {
      return AiException(AiErrorKind.rateLimit, serverMsg.isEmpty ? '请求过于频繁' : serverMsg, statusCode: status);
    }
    if (status >= 500) {
      return AiException(AiErrorKind.server, serverMsg.isEmpty ? 'AI 服务端异常' : serverMsg, statusCode: status);
    }
    if (status == 404) {
      return AiException(AiErrorKind.badResponse, '端点或模型不存在（404）${serverMsg.isEmpty ? '' : '：$serverMsg'}', statusCode: status);
    }
    return AiException(
      AiErrorKind.badResponse,
      serverMsg.isEmpty ? 'HTTP $status' : 'HTTP $status：$serverMsg',
      statusCode: status,
    );
  }

  String _extractError(dynamic data) {
    try {
      if (data is String) {
        final decoded = jsonDecode(data);
        if (decoded is Map) return _extractError(decoded);
        return data.length > 200 ? data.substring(0, 200) : data;
      }
      if (data is Map) {
        final err = data['error'];
        if (err is Map) {
          return (err['message'] ?? err['code'] ?? '').toString();
        }
        if (err != null) return err.toString();
        final msg = data['message'] ?? data['msg'] ?? data['detail'] ?? data['error_msg'];
        if (msg != null) return msg.toString();
      }
    } catch (_) {}
    return '';
  }

  String _short(String? s) {
    if (s == null) return '';
    final oneLine = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return oneLine.length > 160 ? '${oneLine.substring(0, 160)}…' : oneLine;
  }
}