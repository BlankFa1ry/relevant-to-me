/// 全局常量：状态机取值、规则阈值、选项列表。
library;

const String kAppName = '与我有关';
const String kAppVersion = '0.7.2';
const String kAppTagline = '以你的知识水位为中心，重组信息流';

/// 内容供给第二层（v0.6 S3）：用户主动「存一篇好文章」带入的文章用这个哨兵 subscriptionId，
/// 不占用 subscriptions 表；articles 同库、同 ZPD、同导出。
const int kUserImportSubscriptionId = 0;

/// 内容供给第三层（v0.6 S4）：内置离线内容包补位文章用这个哨兵 subscriptionId，不在订阅列表里展示。
const int kOfflinePackSubscriptionId = -2;

const String kUserImportSourceTitle = '用户带入';
const String kOfflinePackSourceTitle = '内置内容';

/// 统一把 subscriptionId 映射成来源显示名（RSS 订阅 / 用户带入 / 内置内容）
String displaySourceTitle(int subscriptionId, Map<int, String> subTitles) {
  if (subTitles.containsKey(subscriptionId)) return subTitles[subscriptionId]!;
  if (subscriptionId == kUserImportSubscriptionId) return kUserImportSourceTitle;
  if (subscriptionId == kOfflinePackSubscriptionId) return kOfflinePackSourceTitle;
  return '未知来源';
}

/// 规格 §6.2 文章生命周期
class ArticleStatus {
  static const fetched = 'fetched';
  static const scored = 'scored';
  static const selectedToday = 'selected_today';
  static const delivered = 'delivered';
  static const read = 'read';
  static const skipped = 'skipped';
  static const deferred = 'deferred';
  static const cooldown = 'cooldown';
  static const expired = 'expired';
  static const activated = 'activated';
}

/// 每日精选状态
class PickStatus {
  static const pending = '待读';
  static const read = '已读';
  static const skipped = '跳过';
  static const expired = '过期';
}

/// 水位标记（卡片角标）
class WaterMark {
  static const reach = '够得着'; // 水位 +1：应推送区
  static const review = '复习'; // 水位内：复习区
  static const challenge = '略挑战'; // 水位 +2：冷却区（仅冷却激活后预告）
}

/// 冷却池分区
class CooldownZone {
  static const far = '太远';
  static const duplicate = '重复';
  static const watch = '信源待观察';
  static const all = [far, duplicate, watch];
}

/// 水位证据触发类型（规格 §5.5 + 扩展 highlight_not_read）
class TriggerType {
  static const readSuccess = 'read_success';
  static const highlightUnderstood = 'highlight_confirmed_understood';
  static const highlightBlurry = 'highlight_shown_blurry';
  static const highlightNotRead = 'highlight_not_read';
  static const skipTooHard = 'skip_too_hard';
  static const manual = 'manual';

  /// 「懂」类证据
  static const strong = {readSuccess, highlightUnderstood};

  static String label(String t) {
    switch (t) {
      case readSuccess:
        return '读完一篇';
      case highlightUnderstood:
        return '高亮并确认「懂」';
      case highlightBlurry:
        return '高亮标记「模糊」';
      case highlightNotRead:
        return '高亮标记「没读过」';
      case skipTooHard:
        return '标记「太难」';
      case manual:
        return '手动校准';
      default:
        return t;
    }
  }
}

/// v0.6.2 H6：读完后的三选反馈（紧跟真实读完判定之后，映射到既有 v0.5.2 双向校准证据）
class ReadFeedback {
  static const understood = '懂了';
  static const half = '半懂';
  static const confused = '没懂';
  static const all = [understood, half, confused];

  static String toTrigger(String feedback) {
    switch (feedback) {
      case understood:
        return TriggerType.highlightUnderstood;
      case half:
        return TriggerType.highlightBlurry;
      default:
        return TriggerType.highlightNotRead;
    }
  }
}

/// 高亮即时自评
class SelfRating {
  static const understood = '懂';
  static const blurry = '模糊';
  static const notRead = '没读过';
  static const all = [understood, blurry, notRead];

  static String toTrigger(String rating) {
    switch (rating) {
      case understood:
        return TriggerType.highlightUnderstood;
      case blurry:
        return TriggerType.highlightBlurry;
      default:
        return TriggerType.highlightNotRead;
    }
  }
}

/// 跳过 / 不感兴趣原因
class SkipReason {
  static const tooHard = '太难';
  static const irrelevant = '无关';
  static const duplicate = '重复';
  static const badSource = '信源差';
  static const later = '稍后';
  static const all = [tooHard, irrelevant, duplicate, badSource];

  /// v0.6.0 F4：四类「不感兴趣」各自的冷却天数（与 ArticleService.skipArticle 写入的 expireAt 保持一致）。
  static int cooldownDays(String reason) {
    switch (reason) {
      case tooHard:
        return 3;
      case irrelevant:
        return 30;
      case duplicate:
        return 14;
      case badSource:
        return 30;
      default:
        return 1;
    }
  }

  /// v0.6.0 F4：弹窗里逐项展示的具体后果（不再笼统写「进入冷却池」）。
  static String consequence(String reason) {
    switch (reason) {
      case tooHard:
        return '3 天内不再推这篇；并记一次「太难」证据，等所在领域水位涨上来再重新评估';
      case irrelevant:
        return '30 天内不再推这篇，之后才重新进入候选';
      case duplicate:
        return '14 天内不再推这篇，之后才重新进入候选';
      case badSource:
        return '30 天内不再推该文章，并降低该来源权重（连续 2 次「信源差」会自动降权）';
      default:
        return '';
    }
  }

  /// v0.6.0 F4：跳过后的补位说明（今日 10 条不即时补位）。
  static const noBackfillHint = '跳过不会立刻补位：今日 10 条保持不变，想多看可点页面底部「加载更多」。';

  /// v0.6.0 F4：同一来源连续被标记「信源差」达到该次数后自动降权。
  static const badSourceDownweightThreshold = 2;
}

/// 自动更新间隔选项（v0.3）：(小时, 文案)
const kAutoRefreshOptions = <(int, String)>[
  (6, '每 6 小时'),
  (12, '每 12 小时'),
  (24, '每天'),
  (0, '关闭'),
];

class DepthTag {
  static const news = '快讯';
  static const analysis = '解读';
  static const longform = '长文';
  static const all = [news, analysis, longform];

  static String fromLength(int plainLength) {
    if (plainLength < 600) return news;
    if (plainLength < 2500) return analysis;
    return longform;
  }

  /// 深度 → 所需水位基数
  static int baseLevel(String? tag) {
    switch (tag) {
      case news:
        return 1;
      case analysis:
        return 2;
      case longform:
        return 4;
      default:
        return 2;
    }
  }
}

/// §6.4 / §11 规则常量
class RuleConstants {
  static const int maxWaterLevel = 5;
  static const int minWaterLevel = 0;
  static const int dailyPickLimit = 10;
  /// v0.5：今日流滑到底自动加载下一批（每批 10 条），一天最多 40 条
  static const int dailyPickPageSize = 10;
  static const int dailyPickHardLimit = 40;
  static const int strongEvidenceNeeded = 3;
  static const int skippedOnboardingBehaviorThreshold = 20;
  static const int aiMaxRetries = 2;
  static const int aiBreakerThreshold = 3;
  static const int defaultLevelKnownDomain = 2;
  /// 自动识别领域的基础起步水位；v0.5.2 起实际起步水位由 `initialAutoDomainLevel(阶段, 深度偏好)` 动态给出（1–3）。
  static const int defaultLevelAutoDomain = 1;
  /// v0.5.2（P2-28）：动态初始水位上限——自动识别领域最高从 Lv.3 起步，绝不直接给到 Lv.4/5，保证长文/高难内容仍受 ZPD 守门。
  static const int maxAutoDomainInitialLevel = 3;
  /// v0.5.2（P2-29）：自动水位下降规则。
  /// - 同一领域近 30 天内、至少 2 篇不同文章「连续 3 次太难」；或「没读过」连续 2 次且近 14 天无「懂」类证据；
  /// - 每次只降 1 级（退半档）；7 天内最多降 1 次；降后 14 天冷静期；手动校准后 7 天内冻结自动下降。
  static const int downgradeSkipStreak = 3;
  static const int downgradeSkipDistinctArticles = 2;
  static const int downgradeNotReadStreak = 2;
  static const int downgradeSkipWindowDays = 30;
  static const int downgradeNotReadNoStrongDays = 14;
  static const int downgradeCooldownDays = 14;
  static const int downgradeManualFreezeDays = 7;
  static const int defaultLevelOtherDomain = 1;
  /// v0.5.1：AI 自动新建领域（source=AI聚类）的总上限，与本地自动识别上限（8）一致；
  /// 并且遵守用户删除领域的墓碑（domain.deleted.<name>），不再把删掉的领域建回来。
  static const int maxAiCreatedDomains = 8;
  /// v0.5.1：AI 理由增强的最低行为数（读过 / 跳过 / 收藏 / 笔记过的文章去重数）。
  /// v0.4 要求 ≥20，冷启动几乎永远不触发；改为 ≥3 且只在有画像证据时触发，并并发限流。
  static const int aiReasonMinBehavior = 3;
  static const int aiReasonConcurrency = 3;
  static const int maxPicksPerDomain = 3;

  /// v0.4：每日精选单来源上限（信源很多时启用，避免同一家刷屏）
  static const int maxPicksPerSource = 2;

  /// v0.4：目标 / 阶段命中分阈值（用于理由引用与加分）；v0.5.2 起不再用于越过水位冷却。
  static const double goalOverrideThreshold = 0.34;
  static const int defaultTimeoutMs = 15000;
  static const double defaultTemperature = 0.3;

  /// v0.6.1 G1：省 token 与缓存护栏
  static const int aiTagDailyLimit = 20;
  static const int aiTagMaxTokens = 350;
  static const int aiReasonMaxTokens = 80;
  static const int aiReasonBatchMaxTokens = 600;
  static const int aiConceptMaxTokens = 400;
  static const int aiCacheTtlDays = 30;
  static const int aiReasonEvidenceTopK = 5;
}

/// 问卷 Q1 选项
const kStageOptions = [
  '在校学生',
  '初入职场（0–3 年）',
  '业务骨干（3–8 年）',
  '团队 / 业务负责人',
  '自由职业 / 独立创作者',
  '转换赛道 / 间隔期',
  '其他（自行填写）',
];

/// 问卷 Q3 负向标签及本地匹配关键词
const Map<String, List<String>> kDislikeKeywords = {
  '娱乐八卦': ['娱乐圈', '八卦', '绯闻', '恋情', '离婚', '婚礼', '综艺', '偶像', '粉丝'],
  '明星绯闻': ['绯闻', '明星', '私生活', '出轨'],
  '体育赛事': ['比分', '赛季', '转会', '世界杯', 'NBA', '欧冠', '进球', '球员'],
  '情感鸡汤': ['鸡汤', '正能量', '治愈系', '情感语录', '致自己', '余生'],
  '成功学': ['成功学', '逆袭', '财富自由', '认知升级', '底层逻辑', '狠人'],
  '游戏电竞': ['电竞', '手游', '端游', '版本更新', '皮肤', '开黑'],
  '广告营销': ['限时优惠', '折扣', '促销', '领券', '团购', '带货'],
  '恐怖惊悚': ['惊悚', '恐怖片', '灵异', '凶宅'],
  '短视频直播': ['直播带货', '短视频', '网红', '主播'],
  '宗教玄学': ['风水', '算命', '占卜', '塔罗', '因果报应'],
  '军事冲突': ['战况', '导弹', '军演', '空袭', '前线'],
  '股票荐股': ['荐股', '涨停', '牛股', '抄底', '个股', 'A股'],
  '养生保健': ['偏方', '排毒', '秘方', '包治', '特效药'],
  '职场内卷': ['内卷', 'PUA', '办公室政治', '站队'],
};

const kDislikeOptions = [
  '娱乐八卦',
  '明星绯闻',
  '体育赛事',
  '情感鸡汤',
  '成功学',
  '游戏电竞',
  '广告营销',
  '恐怖惊悚',
  '短视频直播',
  '宗教玄学',
  '军事冲突',
  '股票荐股',
  '养生保健',
  '职场内卷',
];

/// 问卷 Q5 预设领域
const kKnownDomainOptions = [
  '人工智能',
  '互联网科技',
  '商业财经',
  '创业投资',
  '产品设计',
  '编程开发',
  '人文历史',
  '心理学',
  '科学科普',
  '健康医学',
  '教育学习',
  '文化艺术',
  '职场管理',
  '生活方式',
];

/// 领域名称 → 本地识别关键词（用于无 AI 时的本地标注与领域自动生长）
/// v0.2：扩充词库，让「离线个性化引擎」在完全不联网、不用 AI 时也能较准地把文章归到领域。
const Map<String, List<String>> kDomainKeywords = {
  '人工智能': ['人工智能', 'AI', '大模型', '机器学习', '深度学习', 'AIGC', '智能体', 'Agent', 'GPT', '神经网络', '算力', 'LLM', '提示词', '生成式', '多模态', '具身智能', '推理模型', 'RAG', '微调', 'DeepSeek', 'Claude', 'OpenAI', 'Gemini', '千问', '通义', '文心', '豆包', 'Kimi', 'Gemini', 'Transformer'],
  '互联网科技': ['互联网', 'App', '平台', '流量', '用户增长', '社交媒体', '电商', '数字化', '科技公司', '开源', '手机', '芯片', '数码', '硬件', '操作系统', '鸿蒙', '安卓', 'Android', 'iOS', '苹果', '华为', '小米', '荣耀', '特斯拉', '新能源车', '智能汽车', '机器人', '无人机', '卫星', '空间计算', 'XR', 'VR', 'AR'],
  '商业财经': ['商业', '财经', '营收', '利润', '财报', '市场', '消费', '零售', '品牌', '供应链', '经济', '企业', '公司', '上市', 'IPO', '市值', '股价', '融资', '并购', '垄断', '关税', '出口', '内需', '央行', '美联储', '利率', '通胀', 'GDP', '税'],
  '创业投资': ['创业', '融资', '投资', 'VC', 'PE', '估值', '赛道', '孵化', '初创', '退出', '天使轮', 'A轮', 'B轮', 'IPO', '独角兽', '商业计划', '创始人'],
  '产品设计': ['产品设计', '产品经理', '用户体验', 'UI', 'UX', '交互设计', '设计系统', '原型', '需求分析', '可用性', '体验设计', '服务设计', '信息架构', '视觉设计', '用户研究', '需求文档', 'PRD', '增长产品', 'B端', 'C端'],
  '编程开发': ['编程', '代码', '开发', '程序员', 'API', 'Git', '框架', '编译器', '数据库', 'Python', 'JavaScript', 'TypeScript', '算法', '软件工程', '前端', '后端', '架构', '微服务', '云原生', 'Docker', 'Kubernetes', 'Linux', 'Flutter', 'Rust', 'Golang', 'Java', '开源项目', 'GitHub', 'SDK', '接口'],
  '人文历史': ['历史', '文化', '哲学', '文学', '古代', '王朝', '艺术史', '思想', '人文', '考古', '文明', '民国', '唐宋', '明清', '读书', '人物', '传记', '社会', '人类学', '社会学'],
  '心理学': ['心理学', '认知', '情绪', '行为科学', '心理', '焦虑', '抑郁', '动机', '习惯', '正念', '内耗', '压力', '幸福感', '自我', '人格', '依恋', '心智'],
  '科学科普': ['科学', '物理', '化学', '生物', '天文', '量子', '宇宙', '实验', '研究', '论文', '基因', '气候', '科普', '数学家', '物理学家', '诺贝尔', 'Nature', 'Science', 'NASA', '引力波', '核聚变', '碳中和', '物种', '演化'],
  '健康医学': ['健康', '医学', '疾病', '医生', '药物', '营养', '睡眠', '运动', '临床', '疫苗', '医院', '患者', '治疗', '诊断', '肿瘤', '免疫', '心血管', '减脂', '跑步', '体检', '康复'],
  '教育学习': ['教育', '学习', '学校', '教师', '课程', '考试', '大学', '研究生', '知识', '教学', '课堂', '子女教育', '读书笔记', '学习方法', '终身学习', '培训', '留学', '高考', '考研'],
  '文化艺术': ['文学', '小说', '电影', '音乐', '绘画', '摄影', '戏剧', '建筑', '设计美学', '艺术', '展览', '博物馆', '导演', '演员', '唱片', '策展', '美术馆', '手工艺', '书法'],
  '职场管理': ['职场', '管理', '团队', '领导力', '绩效', '沟通', '组织', '招聘', '晋升', 'OKR', '汇报', '会议', '同事', '老板', '远程办公', '效率', '时间管理', '项目管理', '裁员', '跳槽', '副业', '自由职业', '创业公司'],
  '生活方式': ['生活', '旅行', '美食', '家居', '收纳', '理财', '效率工具', '阅读', '极简', '咖啡', '露营', '徒步', '装修', '租房', '好物', '桌面', '记账', '断舍离', '亲子', '宠物', '菜谱', '穿搭'],
};

/// 首次订阅建议（公开 RSS / Atom）。
/// v0.6（内容供给 S1）：**首启源治理重排**——首启只安装 11 个「中文优先、深度优先、更新稳定」的源：
/// - 中新网压到 2 个频道（滚动 + 财经），不再一家占 9 个频道；
/// - 英文源只保留 MIT Technology Review 1 个；
/// - 中文深度 / 稳定源顶进首启：界面新闻、华尔街见闻、虎嗅、钛媒体、量子位、少数派、阮一峰的网络日志、InfoQ 中文（共 8 个）；
/// - 原首启里其余 23 个源**不删除**，全部降为可选推荐源（`builtin: false`），用户仍可在订阅页按需添加。
/// v0.4/v0.5 逐一联网探活 + 校验最近 72 小时内有更新，全量 78 个预设源（内置 11 + 可选 67）。
/// 说明：新华社、人民网的官方 RSS 早已停更，不纳入；综合新闻用持续更新的中国新闻网（滚动）与界面新闻。
class FeedPreset {
  final String title;
  final String url;
  final String category;
  final String note;
  final bool builtin;
  const FeedPreset(this.title, this.url, this.category, this.note, {this.builtin = false});
}

const kFeedPresets = <FeedPreset>[
  // ================= 首启内置源（v0.6 S1 重排：11 个 = 中新网 2 + 中文深度 8 + 英文 1）=================
  // ---- 综合新闻（2）----
  FeedPreset('中国新闻网', 'https://www.chinanews.com.cn/rss/scroll-news.xml', '综合新闻', '中新网全天滚动国内外要闻', builtin: true),
  FeedPreset('界面新闻', 'https://a.jiemian.com/index.php?m=article&a=rss', '综合新闻', '商业、公司与社会新闻（中文深度）', builtin: true),
  // ---- 财经（1）----
  FeedPreset('华尔街见闻', 'https://dedicated.wallstreetcn.com/rss.xml', '财经', '全球市场与宏观财经（中文深度）', builtin: true),
  // ---- 商业科技（2）----
  FeedPreset('虎嗅', 'https://www.huxiu.com/rss/0.xml', '商业科技', '商业评论与产业观察（中文深度）', builtin: true),
  FeedPreset('钛媒体', 'https://www.tmtpost.com/rss.xml', '商业科技', '科技商业与产业新知（中文深度）', builtin: true),
  // ---- 人工智能 / 技术 / 数字生活（4）----
  FeedPreset('量子位', 'https://www.qbitai.com/feed', '人工智能', 'AI 行业前沿追踪（中文深度）', builtin: true),
  FeedPreset('InfoQ 中文', 'https://www.infoq.cn/feed', '技术', '软件工程与架构深度内容（中文深度）', builtin: true),
  FeedPreset('少数派', 'https://sspai.com/feed', '效率与数字生活', '高质量效率工具与方法论（中文深度）', builtin: true),
  FeedPreset('阮一峰的网络日志', 'https://www.ruanyifeng.com/blog/atom.xml', '技术', '科技随笔与每周科技动态（中文深度）', builtin: true),
  // ---- 英文（1）----
  FeedPreset('MIT Technology Review', 'https://www.technologyreview.com/feed/', '科学科普', '前沿科技与深度报道（英文）', builtin: true),
  // ---- 首启保留：中新网财经（财经频道择一；滚动 + 财经 = 中新网 2 个频道）----
  FeedPreset('中新网财经', 'https://www.chinanews.com.cn/rss/finance.xml', '财经', '财经与产业经济新闻', builtin: true),

  // ================= 可选推荐源（原首启降级 23 个 + 原可选，均保留不删）=================
  // ---- 原首启降为可选（23）----
  FeedPreset('雪球·今日话题', 'https://xueqiu.com/hots/topic/rss', '财经', '投资者社区热门讨论'),
  FeedPreset('爱范儿', 'https://www.ifanr.com/feed', '商业科技', '消费科技与数码'),
  FeedPreset('IT之家', 'https://www.ithome.com/rss/', '商业科技', '软硬件与数码快讯'),
  FeedPreset('小众软件', 'https://www.appinn.com/feed/', '效率与数字生活', '有趣实用的小工具'),
  FeedPreset('Solidot', 'https://www.solidot.org/index.rss', '科学科普', '奇客资讯与科技简讯'),
  FeedPreset('Quanta Magazine', 'https://www.quantamagazine.org/feed/', '科学科普', '数学、物理与生命科学科普（英文）'),
  FeedPreset('豆瓣最受欢迎的书评', 'https://www.douban.com/feed/review/book', '文化读书', '豆瓣用户的书评精选'),
  FeedPreset('中新网文化', 'https://www.chinanews.com.cn/rss/culture.xml', '文化读书', '文化、文学与文艺资讯'),
  FeedPreset('Aeon', 'https://aeon.co/feed.rss', '文化读书', '哲学、心理与思想长文（英文）'),
  FeedPreset('中新网健康', 'https://www.chinanews.com.cn/rss/health.xml', '健康医学', '健康、医疗与养生资讯'),
  FeedPreset('中新网教育', 'https://www.chinanews.com.cn/rss/edu.xml', '教育学习', '校园、考试与教育政策'),
  FeedPreset('芥末堆', 'https://www.jiemodui.com/rss', '教育学习', '教育行业与学习方式观察'),
  FeedPreset('人人都是产品经理', 'https://www.woshipm.com/feed', '产品与职场', '产品、运营与内容创作方法'),
  FeedPreset('Psyche', 'https://psyche.co/feed.rss', '心理成长', '自我、情绪与心理学科普（英文）'),
  FeedPreset('Farnam Street', 'https://fs.blog/feed/', '心理成长', '思维模型与决策方法（英文）'),
  FeedPreset('中新网国际', 'https://www.chinanews.com.cn/rss/world.xml', '综合新闻', '国际时政与全球热点'),
  FeedPreset('中新网国内', 'https://www.chinanews.com.cn/rss/china.xml', '综合新闻', '国内时政与地方要闻'),
  FeedPreset('中新网社会', 'https://www.chinanews.com.cn/rss/society.xml', '社会', '社会民生与人间百态'),
  FeedPreset('中新网体育', 'https://www.chinanews.com.cn/rss/sports.xml', '体育', '体育赛事与综合体育新闻'),
  FeedPreset('东方财富', 'https://rss.eastmoney.com/rss_partener.xml', '财经', '股市、财经与市场快讯'),
  FeedPreset('NPR News', 'https://feeds.npr.org/1001/rss.xml', '综合新闻', '美国公共广播新闻网要闻（英文）'),
  FeedPreset('Lifehacker', 'https://lifehacker.com/rss', '效率与数字生活', '生活效率、数码与实用技巧（英文）'),
  FeedPreset('Apartment Therapy', 'https://www.apartmenttherapy.com/main.rss', '生活方式', '家居、收纳与居住生活（英文）'),
  // ---- 原可选推荐源（44）----
  FeedPreset('掘金', 'https://juejin.cn/rss', '编程开发', '中文开发者技术社区'),
  FeedPreset('开源中国', 'https://www.oschina.net/news/rss', '编程开发', '开源社区与国产软件资讯'),
  FeedPreset('博客园', 'https://feed.cnblogs.com/blog/sitehome/rss/', '编程开发', '中文开发者技术随笔'),
  FeedPreset('美团技术团队', 'https://tech.meituan.com/feed/', '编程开发', '一线互联网工程实践长文'),
  FeedPreset('HelloGitHub', 'https://hellogithub.com/rss', '编程开发', '每月分享有趣的开源项目'),
  FeedPreset('GitHub Blog', 'https://github.blog/feed/', '编程开发', 'GitHub 官方工程与开源动态（英文）'),
  FeedPreset('Hacker News', 'https://hnrss.org/frontpage', '编程开发', '海外技术圈热门（英文）'),
  FeedPreset('Simon Willison\'s Weblog', 'https://simonwillison.net/atom/everything/', '人工智能', '一线开发者看 AI 与工具（英文）'),
  FeedPreset('月光博客', 'https://www.williamlong.info/rss.xml', '互联网科技', '独立博客，科技与社会观察'),
  FeedPreset('异次元软件', 'https://www.iplaysoft.com/feed', '效率与数字生活', '软件与互联网应用推荐'),
  FeedPreset('NASA', 'https://www.nasa.gov/rss/dyn/breaking_news.rss', '科学科普', 'NASA 官方新闻（英文）'),
  FeedPreset('ScienceDaily', 'https://www.sciencedaily.com/rss/all.xml', '科学科普', '每日科学研究速递（英文）'),
  FeedPreset('Ars Technica', 'https://feeds.arstechnica.com/arstechnica/index', '互联网科技', '深度科技报道（英文）'),
  FeedPreset('Wired', 'https://www.wired.com/feed/rss', '互联网科技', '科技与生活方式报道（英文）'),
  FeedPreset('The Verge', 'https://www.theverge.com/rss/index.xml', '互联网科技', '全球科技媒体（英文）'),
  FeedPreset('Medical Xpress', 'https://medicalxpress.com/rss-feed/', '健康医学', '医学科研进展（英文）'),
  FeedPreset('STAT', 'https://www.statnews.com/feed/', '健康医学', '医疗健康产业新闻（英文）'),
  FeedPreset('豆瓣最受欢迎影评', 'https://www.douban.com/feed/review/movie', '文化读书', '豆瓣用户的影评精选'),
  FeedPreset('Literary Hub', 'https://lithub.com/feed/', '文化读书', '文学与书籍文化（英文）'),
  FeedPreset('The Marginalian', 'https://www.themarginalian.org/feed/', '文化读书', '文学、艺术与人生随笔（英文）'),
  FeedPreset('懂球帝', 'https://www.dongqiudi.com/rss', '体育', '足球资讯与评论'),
  // ---- v0.5 新增可选（23 个，均已逐源联网验证，2026-12-26 有更新）----
  FeedPreset('Fast Company', 'https://www.fastcompany.com/rss', '商业科技', '商业创新、设计与职场（英文）'),
  FeedPreset('Entrepreneur', 'https://www.entrepreneur.com/latest.rss', '创业投资', '创业、经营与小生意方法（英文）'),
  FeedPreset('MarketWatch', 'https://feeds.content.dowjones.io/public/rss/mw_topstories', '财经', '市场头条与个人理财（英文）'),
  FeedPreset('CNBC Top', 'https://www.cnbc.com/id/100003114/device/rss/rss.html', '财经', '全球市场与商业头条（英文）'),
  FeedPreset('NPR Business', 'https://feeds.npr.org/1006/rss.xml', '财经', '商业与经济报道（英文）'),
  FeedPreset('NPR Health', 'https://feeds.npr.org/1128/rss.xml', '健康医学', '公共健康与医学新闻（英文）'),
  FeedPreset('NPR Science', 'https://feeds.npr.org/1027/rss.xml', '科学科普', '科学发现与自然报道（英文）'),
  FeedPreset('Phys.org', 'https://phys.org/rss-feed/', '科学科普', '物理、生命科学与技术研究速递（英文）'),
  FeedPreset('InsideEVs', 'https://insideevs.com/rss/articles/all/', '汽车出行', '电动车与汽车产业新闻（英文）'),
  FeedPreset('Electrek', 'https://electrek.co/feed/', '汽车出行', '新能源车与自动驾驶追踪（英文）'),
  FeedPreset('ESPN', 'https://www.espn.com/espn/rss/news', '体育', '全球体育赛事与评论（英文）'),
  FeedPreset('Variety', 'https://variety.com/feed/', '影视娱乐', '影视、音乐与娱乐产业（英文）'),
  FeedPreset('EdSurge', 'https://www.edsurge.com/articles_rss', '教育学习', '教育科技与学习方式（英文）'),
  FeedPreset('Inside Higher Ed', 'https://www.insidehighered.com/rss.xml', '教育学习', '高等教育观察与就业（英文）'),
  FeedPreset('Google Blog', 'https://blog.google/rss/', '互联网科技', 'Google 官方产品与 AI 动态（英文）'),
  FeedPreset('Android Authority', 'https://www.androidauthority.com/feed/', '效率与数字生活', '安卓生态与手机评测（英文）'),
  FeedPreset('9to5Mac', 'https://9to5mac.com/feed/', '效率与数字生活', '苹果生态与数码新闻（英文）'),
  FeedPreset('MacRumors', 'https://feeds.macrumors.com/MacRumors-All', '效率与数字生活', '苹果硬件与系统动态（英文）'),
  FeedPreset('Mashable', 'https://mashable.com/feeds/rss/all', '数字生活', '数码、娱乐与网络文化（英文）'),
  FeedPreset('Product Hunt', 'https://www.producthunt.com/feed', '产品与职场', '全球新产品发布（英文）'),
  FeedPreset('UX Collective', 'https://uxdesign.cc/feed', '产品与职场', '用户体验与产品设计（英文）'),
  FeedPreset('Lenny\'s Newsletter', 'https://www.lennysnewsletter.com/feed', '产品与职场', '一线产品经理的增长与职场方法（英文）'),
  FeedPreset('Ness Labs', 'https://nesslabs.com/feed/', '心理成长', '认知、专注力与心智模型（英文）'),
];

/// 首次启动自动写入的内置默认源
List<FeedPreset> get kBuiltinFeeds => kFeedPresets.where((p) => p.builtin).toList();

/// BYOK 常见 OpenAI 兼容端点
class ProviderPreset {
  final String label;
  final String baseUrl;
  final String modelHint;
  const ProviderPreset(this.label, this.baseUrl, this.modelHint);
}

const kProviderPresets = <ProviderPreset>[
  ProviderPreset('DeepSeek', 'https://api.deepseek.com/v1', 'deepseek-chat'),
  ProviderPreset('通义千问', 'https://dashscope.aliyuncs.com/compatible-mode/v1', 'qwen-plus'),
  ProviderPreset('智谱 GLM', 'https://open.bigmodel.cn/api/paas/v4', 'glm-4-flash'),
  ProviderPreset('Kimi', 'https://api.moonshot.cn/v1', 'moonshot-v1-8k'),
  ProviderPreset('硅基流动', 'https://api.siliconflow.cn/v1', 'Qwen/Qwen2.5-7B-Instruct'),
  ProviderPreset('OpenAI', 'https://api.openai.com/v1', 'gpt-4o-mini'),
  ProviderPreset('豆包·火山方舟', 'https://ark.cn-beijing.volces.com/api/v3', 'doubao-1-5-pro-32k-250115'),
  ProviderPreset('百度千帆', 'https://qianfan.baidubce.com/v2', 'ernie-4.5-turbo-128k'),
  ProviderPreset('MiniMax', 'https://api.minimaxi.com/v1', 'MiniMax-Text-01'),
  ProviderPreset('阶跃星辰', 'https://api.stepfun.com/v1', 'step-2-16k'),
];

/// AppState 键名
class StateKeys {
  static const onboardingStep = 'onboarding.step';
  static const onboardingDone = 'onboarding.done';
  static const onboardingSkipped = 'onboarding.skipped';
  static const pureRss = 'settings.pure_rss';
  static const breakerOpen = 'ai.breaker.open';
  static const breakerCause = 'ai.breaker.cause';
  static const breakerConsecutive = 'ai.breaker.consecutive';
  static const breakerLastCode = 'ai.breaker.last_code';
  static const breakerOpenedAt = 'ai.breaker.opened_at';
  static const breakerOpenCount = 'ai.breaker.open_count';
  static const firstPickReady = 'onboarding.first_pick_ready';
  static const lastWeeklySeen = 'weekly.last_seen';
  /// 首次启动的内置默认订阅源是否已写入（v0.2）
  static const defaultsSeeded = 'defaults.seeded.v2';
  /// v0.4：26 个内置信源是否已补齐（老用户升级后自动补上新增的内置源）
  static const defaultsSeededV4 = 'defaults.seeded.v4';
  /// v0.4：数据迁移是否完成（自动领域水位 2→1、作废旧规则生成的今日精选）
  static const migrationV4 = 'migration.v4.done';
  /// v0.5：新增的扩充信源是否已补齐
  static const defaultsSeededV5 = 'defaults.seeded.v5';
  /// v0.5 迁移标记
  static const migrationV5 = 'migration.v5.done';
  /// v0.5.2：动态初始水位迁移（老用户自动领域按新规则重定起步水位、作废旧规则未动过的今日精选）
  static const migrationV52 = 'migration.v5.2.done';
  /// v0.5.2：本地领域自动识别的增量扫描缓存（JSON：{"lastId": int, "pool": int, "counts": {name: hits}}）
  static const autoDomainHitsCache = 'domains.autohits.v1';
  /// v0.5：画像补充信息（JSON）：职位 / 现状 / 期望 / 项目经历
  static const profileExtra = 'profile.extra';
  /// v0.6 S2：每个订阅源最近一次成功抓取时间（ISO8601）；用于源健康看板「最近成功时间」
  static String feedLastSuccess(int subscriptionId) => 'feed.last_success.$subscriptionId';
  /// v0.6.0 F4：同一订阅源被标记「信源差」的累计次数
  static String sourceBadCount(int subscriptionId) => 'feed.source_bad_count.$subscriptionId';
  /// v0.6.0 F4：同一订阅源连续 2 次「信源差」后自动降权标记（'1' = 已降权）
  static String sourceDownweighted(int subscriptionId) => 'feed.source_downweighted.$subscriptionId';
  /// v0.6.0 F7：该源最近一次抓取是否属于「纯跳转摘要源」（'1' / '0'）
  static String feedSummaryOnly(int subscriptionId) => 'feed.summary_only.$subscriptionId';
  /// v0.6 S5：用户自行填写的 RSSHub 实例地址（可选桥接；为空 = 不启用，绝不内置默认值）
  static const rsshubBase = 'settings.rsshub_base';
  /// v0.7.1 M5：今日流「去书架导入一本」轻提示是否已出现过一次
  static const booksImportHintSeen = 'books.import_hint_seen';
  /// v0.7.2 N1：历史提示词脏数据一次性清洗标记
  static const migrationV72 = 'migration.v7.2.done';
  /// 自动更新间隔（小时；0 = 关闭），默认 6 小时（v0.3）
  static const autoRefreshHours = 'settings.auto_refresh_hours';
  /// 上次自动/手动全量更新的时间（ISO8601）
  static const lastAutoRefreshAt = 'feeds.last_auto_refresh_at';
  static String bridgeDense(int articleId) => 'bridge.dense.$articleId';

  /// 「稍后再读」加入时间（ISO8601）与阅读进度（0.00–1.00）
  static String deferAt(int articleId) => 'defer.at.$articleId';
  static String readProgress(int articleId) => 'read.progress.$articleId';

  /// v0.5.1：「读完」时间（ISO8601）。只有真实阅读证据（滚到底 / 有效停留）才写入，
  /// 与「点开过」（articles.read_at）解耦；用来在详情页显示「已读完」并避免重复提示。
  static String readDone(int articleId) => 'read.done.$articleId';

  /// 用户手动删除的领域墓碑：本地自动长领域不再把它建回来（v0.3）
  static String domainDeleted(String name) => 'domain.deleted.$name';
  static String lastPickDate = 'picks.last_date';

  /// v0.6.1 G1：AI 增量标注每日计数、LLM 内容哈希缓存统计、每日 token 上限
  static const aiTagDay = 'ai.tagging.day';
  static const aiTagDayCount = 'ai.tagging.day_count';
  static const aiCacheHits = 'ai.cache.hits';
  static const aiCacheMisses = 'ai.cache.misses';
  static const aiCacheSavedTokens = 'ai.cache.saved_tokens';
  static const aiDailyTokenLimit = 'ai.daily_token_limit';

  /// v0.6.2 H3：首页 3 步上手引导是否已关闭 / 完成（'1' = 不再出现）
  static const onboardingHomeGuideDone = 'onboarding.home_guide.done';

  /// v0.6.2 H6：读完后的三选反馈（懂了 / 半懂 / 没懂）
  static String readFeedback(int articleId) => 'read.feedback.$articleId';

  /// v0.7.0 U2：章节读完标记与阅读进度
  static String chapterDone(int chapterId) => 'book.chapter.done.$chapterId';
  static String chapterProgress(int chapterId) => 'book.chapter.progress.$chapterId';

  /// v0.7.0 U6：每日完成/阅读状态（本机连续天数，不排行不推送）
  static String readingDay(String date) => 'reading.day.$date';
  static String pathSkip(Object pathId, int day) => 'path.skip.$pathId.$day';
  static String milestone(String key) => 'growth.milestone.$key';
}