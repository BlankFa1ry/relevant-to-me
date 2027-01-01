/// v0.5.2（P0-3 方案 B）：应用内 WebView 的导航守门（纯函数，便于单测）。
/// 只允许 http / https 主文档跳转；非 http(s)（mailto:、tel:、intent:、javascript:、file:、content:、data: 等）
/// 一律拦下；常见文件下载链接也拦下（应用内不下载文件，避免绕过隐私口径）。
library;

const _downloadExts = [
  '.apk', '.zip', '.rar', '.7z', '.tar', '.gz', '.exe', '.msi', '.dmg', '.pkg',
  '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.csv',
  '.mp3', '.mp4', '.avi', '.mkv', '.mov', '.flac', '.wav', '.iso', '.bin',
];

bool isHttpUrl(String? url) {
  final s = (url ?? '').trim();
  if (s.isEmpty) return false;
  final lower = s.toLowerCase();
  return lower.startsWith('http://') || lower.startsWith('https://');
}

bool isLikelyDownloadUrl(String? url) {
  final s = (url ?? '').trim();
  if (s.isEmpty) return false;
  String path = s;
  final q = path.indexOf('?');
  if (q >= 0) path = path.substring(0, q);
  final h = path.indexOf('#');
  if (h >= 0) path = path.substring(0, h);
  final lower = path.toLowerCase();
  return _downloadExts.any(lower.endsWith);
}

/// 返回 null 表示允许在应用内打开；否则返回应提示给用户的原因。
String? inAppNavigationBlockReason(String? url) {
  if (!isHttpUrl(url)) return '只允许打开 http / https 网页链接';
  if (isLikelyDownloadUrl(url)) return '应用内不下载文件，可点右上角用浏览器打开';
  return null;
}

/// 两个 URL 是否同站（host 相同，忽略大小写与 www. 前缀差异）
bool isSameSite(String a, String b) {
  String hostOf(String u) {
    try {
      var h = Uri.parse(u).host.toLowerCase();
      if (h.startsWith('www.')) h = h.substring(4);
      return h;
    } catch (_) {
      return '';
    }
  }

  final ha = hostOf(a);
  final hb = hostOf(b);
  return ha.isNotEmpty && ha == hb;
}