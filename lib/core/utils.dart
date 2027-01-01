import 'dart:convert';

/// 本地日期键：yyyy-MM-dd
String dateKey(DateTime d) {
  final l = d.toLocal();
  final m = l.month.toString().padLeft(2, '0');
  final day = l.day.toString().padLeft(2, '0');
  return '${l.year}-$m-$day';
}

DateTime dayStart(DateTime d) {
  final l = d.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// 周一为一周的开始
DateTime weekStart(DateTime d) {
  final s = dayStart(d);
  return s.subtract(Duration(days: s.weekday - DateTime.monday));
}

DateTime weekEnd(DateTime d) => weekStart(d).add(const Duration(days: 7));

String weekKey(DateTime d) => dateKey(weekStart(d));

String isoDate(DateTime? d) => d == null ? null.toString() : d.toLocal().toIso8601String();

DateTime? safeDate(Object? v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v * 1000);
  if (v is String && v.isNotEmpty) {
    return DateTime.tryParse(v)?.toLocal();
  }
  return null;
}

List<String> decodeStringList(String? raw) {
  if (raw == null || raw.trim().isEmpty) return [];
  try {
    final v = jsonDecode(raw);
    if (v is List) return v.map((e) => e.toString()).toList();
  } catch (_) {}
  return [];
}

Map<int, double> decodeTopics(String? raw) {
  final out = <int, double>{};
  if (raw == null || raw.trim().isEmpty) return out;
  try {
    final v = jsonDecode(raw);
    if (v is Map) {
      v.forEach((k, val) {
        final id = int.tryParse(k.toString());
        final rel = double.tryParse(val.toString());
        if (id != null && rel != null) out[id] = rel.clamp(0.0, 1.0).toDouble();
      });
    }
  } catch (_) {}
  return out;
}

String encodeTopics(Map<int, double> topics) {
  if (topics.isEmpty) return '{}';
  return jsonEncode(topics.map((k, v) => MapEntry(k.toString(), double.parse(v.toStringAsFixed(2)))));
}

String encodeList(List<String> list) => jsonEncode(list);

/// 相对时间文案
String humanTime(DateTime? d, {DateTime? now}) {
  if (d == null) return '';
  final n = now ?? DateTime.now();
  final diff = n.difference(d);
  if (diff.inSeconds < 60) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24 && dateKey(d) == dateKey(n)) return '${diff.inHours} 小时前';
  if (dateKey(d) == dateKey(n.subtract(const Duration(days: 1)))) return '昨天';
  if (d.year == n.year) return '${d.month}月${d.day}日';
  return '${d.year}年${d.month}月${d.day}日';
}

String fullTime(DateTime? d) {
  if (d == null) return '';
  final l = d.toLocal();
  String two(int x) => x.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

/// 预计阅读时长（分钟），中文 ~400 字/分钟
int readingMinutes(String? text) {
  if (text == null || text.trim().isEmpty) return 1;
  return (text.trim().length / 400).ceil().clamp(1, 120);
}

/// 有限重试的指数退避
Future<T> retryWithBackoff<T>(
  Future<T> Function(int attempt) action, {
  int maxAttempts = 3,
  Duration baseDelay = const Duration(milliseconds: 600),
  bool Function(Object error)? shouldRetry,
}) async {
  var attempt = 0;
  while (true) {
    try {
      return await action(attempt);
    } catch (e) {
      attempt++;
      final canRetry = attempt < maxAttempts && (shouldRetry?.call(e) ?? true);
      if (!canRetry) rethrow;
      await Future<void>.delayed(baseDelay * (1 << (attempt - 1)));
    }
  }
}