/// v0.7.0 U1/U2/U8：文章、路线步骤、书架章节共用的「真实读完」判定。
///
/// 规则与 v0.5.1 一致：滚到底（>=97%）或有效停留（>=45 秒且读到一半）才算读完；
/// 点开、收藏、点一下按钮都不算。
class ReadingEvidenceRule {
  static const double finishScrollFraction = 0.97;
  static const double halfFraction = 0.45;
  static const int dwellSeconds = 45;
  static const int conceptDwellSeconds = 15;

  static bool shouldFinishByScroll(double scrollFraction, {bool shortArticle = false}) {
    if (shortArticle) return false; // 短文也要经过有效停留，不因打开即读完
    return scrollFraction >= finishScrollFraction;
  }

  static bool shouldFinishByDwell({required double readFraction, required Duration dwell, bool shortArticle = false}) {
    if (dwell.inSeconds < dwellSeconds) return false;
    return shortArticle || readFraction >= halfFraction;
  }

  static bool conceptReadEnough({required Duration dwell, String? feedback}) {
    if (feedback == '我看懂了' || feedback == '还不懂') return true;
    return dwell.inSeconds >= conceptDwellSeconds;
  }
}