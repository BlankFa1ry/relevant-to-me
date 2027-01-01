import 'dart:typed_data';

import 'package:flutter/services.dart';

/// v0.7.2 N2：分享卡保存到系统相册。
///
/// Android 端走 `dev.relevance.relevant_to_me/media` 原生通道：
/// - Android 10+ 使用 MediaStore.Images + IS_PENDING，不需要任何存储权限；
/// - Android 9 及以下没有声明多余权限，无法写入时返回明确权限引导；
/// - 同名同目录图片已存在时返回 duplicate=true，不重复插入。
class GallerySaveResult {
  final bool ok;
  final bool duplicate;
  final String message;
  const GallerySaveResult({required this.ok, this.duplicate = false, required this.message});

  factory GallerySaveResult.success({bool duplicate = false, String fileName = ''}) => GallerySaveResult(
        ok: true,
        duplicate: duplicate,
        message: duplicate ? '这张图已经在相册里了（$fileName），没有重复保存' : '已保存到相册',
      );

  factory GallerySaveResult.failure(String message) => GallerySaveResult(ok: false, message: message);
}

class GallerySaveService {
  static const channelName = 'dev.relevance.relevant_to_me/media';

  final MethodChannel channel;
  GallerySaveService({MethodChannel? channel}) : channel = channel ?? const MethodChannel(channelName);

  Future<GallerySaveResult> saveImage(Uint8List bytes, {required String fileName, String mimeType = 'image/png'}) async {
    if (bytes.isEmpty) return GallerySaveResult.failure('图片生成失败，请稍后再试');
    try {
      final res = await channel.invokeMethod<Map>('saveImageToGallery', {
        'bytes': bytes,
        'fileName': fileName,
        'mimeType': mimeType,
      });
      if (res == null) return GallerySaveResult.failure('系统没有返回保存结果，请重试');
      final ok = res['ok'] == true;
      if (!ok) return GallerySaveResult.failure((res['message'] ?? '保存到相册失败').toString());
      final duplicate = res['duplicate'] == true;
      final name = (res['fileName'] ?? fileName).toString();
      return GallerySaveResult.success(duplicate: duplicate, fileName: name);
    } on PlatformException catch (e) {
      return GallerySaveResult.failure(_platformMessage(e));
    } on MissingPluginException {
      return GallerySaveResult.failure('当前设备不支持保存到相册（仅支持 Android 系统相册）');
    } catch (e) {
      return GallerySaveResult.failure('保存到相册失败：$e');
    }
  }

  static String _platformMessage(PlatformException e) {
    switch (e.code) {
      case 'PERMISSION_REQUIRED':
        return e.message ?? '没有相册写入权限：请到系统设置允许存储权限，或升级到 Android 10 及以上后重试';
      case 'BAD_ARGS':
        return e.message ?? '图片数据为空，请重新生成后再保存';
      case 'SAVE_FAILED':
        return e.message ?? '系统相册写入失败，请检查存储空间后重试';
      default:
        return e.message ?? '保存到相册失败（${e.code}）';
    }
  }
}
