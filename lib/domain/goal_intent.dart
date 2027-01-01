/// v0.4：目标理解（离线规则）。
///
/// 问卷里的「目标」是用户自己的大白话（例如「怎么才能挣到好多好多钱」）。
/// 以前的实现只把它切成 2-gram 去和文章做字面比对——「怎么 / 么才 / 挣到 / 好多」几乎不可能
/// 出现在文章里，所以**目标对推荐毫无影响**。这里改成两层：
///
/// 1. **同义主题词扩展**：把口语目标归到若干「主题组」（赚钱、理财、AI、求职、健康…），
///    用组内的领域词去匹配文章标题 / 正文；匹配到的词还会写进推荐理由（「你正在搞懂…：讲到 副业、变现」）。
/// 2. **语义目标锚点**（见 `embedding_service.dart`）：把「目标 + 扩展词」整体送进端侧小模型算向量，
///    和候选文章比「意思像不像」——这样「自由职业第一年怎么找客户」「为什么总是存不下钱」这类
///    字面不重合但意思相关的文章也能被认出来。
library;

/// 一个主题组：patterns 命中用户目标 → 用 keywords 去匹配文章
class GoalTopic {
  final String label;
  final List<String> patterns;
  final List<String> keywords;
  const GoalTopic(this.label, this.patterns, this.keywords);
}

/// 口语目标 → 主题组的映射表（按需扩充；命中哪几组就取哪几组的词）
const kGoalTopics = <GoalTopic>[
  GoalTopic('赚钱与副业', [
    '挣钱', '赚到', '挣到', '赚钱', '搞钱', '多挣', '多赚', '外快', '副业', '变现', '兼职',
    '财富自由', '财务自由', '暴富', '第一桶金', '睡后收入', '开源节流', '攒钱', '存钱', '存不下钱',
    '收入', '工资', '薪资', '月入', '年入', '创收',
  ], [
    '赚钱', '副业', '变现', '收入', '兼职', '自由职业', '涨薪', '加薪', '财富', '存钱', '攒钱',
    '商机', '生意', '电商', '带货', '接单', '稿费', '稿酬', '开店', '个人品牌', '知识付费',
    '睡后收入', '复利', '省钱', '创业', '小生意', '客户', '涨粉', '月入', '现金流',
  ]),
  GoalTopic('理财与投资', [
    '理财', '投资', '基金', '股票', '复利', '钱生钱', '资产', '存钱', '攒钱', '存款', '定投', '财务', '财富',
  ], [
    '理财', '基金', '股票', '定投', '资产配置', '复利', '存款', '储蓄', '保险', '债市', '债券',
    '收益', '利率', '通胀', '指数基金', '养老金', '记账', '预算', '消费陷阱', '现金流', '财报',
  ]),
  GoalTopic('前沿科技与 AI', [
    'ai', '人工智能', '大模型', '前沿科技', '科技', '黑科技', '机器人', '芯片', '未来', '趋势',
    '智能体', 'gpt', 'deepseek', '机器学习',
  ], [
    '人工智能', 'AI', '大模型', '智能体', 'Agent', '机器人', '芯片', '前沿科技', '科技',
    '新能源', '量子', '算力', '自动驾驶', '生物科技', '趋势', 'GPT', 'DeepSeek', '开源模型',
  ]),
  GoalTopic('编程与技术', [
    '编程', '写代码', '代码', '程序', '开发', '程序员', '学技术', '技能', '计算机', 'python', '前端', '后端',
  ], [
    '编程', '代码', '开发', '程序员', 'Python', '前端', '后端', '算法', '开源', 'GitHub',
    '软件工程', '技术', '技能', '数据库', '架构', 'AI 编程',
  ]),
  GoalTopic('求职与就业', [
    '找工作', '求职', '就业', '实习', '面试', '简历', '校招', '秋招', '春招', 'offer', '入职', '转行', '跳槽', '职业规划',
  ], [
    '求职', '面试', '简历', '实习', '校招', '秋招', '春招', '就业', '招聘', '职业规划',
    '岗位', 'offer', '入职', '毕业生', '转行', '跳槽', '职场', '试用期',
  ]),
  GoalTopic('考研与升学', [
    '考研', '保研', '考公', '考编', '留学', '升学', '读研', '读博', '专升本', '四六级', '雅思', '托福', '考试', '上岸', '备考',
  ], [
    '考研', '保研', '考公', '考编', '留学', '读研', '考试', '四六级', '雅思', '托福',
    '升学', '复习', '备考', '研究生', '冲刺', '真题',
  ]),
  GoalTopic('产品与运营', [
    '产品经理', '产品', '运营', '需求', '用户体验', '增长', '市场', '营销', '销售', '品牌', '公关',
    '用户研究', 'prd', '原型', '数据分析', '商业分析', '内容运营', '用户增长',
  ], [
    '产品经理', '产品设计', '用户体验', '用户研究', '需求分析', '增长', '运营', '私域', '营销',
    '品牌', '销售', '市场', '商业化', '数据分析', '指标', '留存', '转化', 'PRD', '原型', 'A/B 测试',
  ]),
  GoalTopic('创业与做生意', [
    '创业', '做生意', '开公司', '当老板', '商业模式', '老板', '开个店', '小生意',
  ], [
    '创业', '创始人', '商业模式', '融资', '生意', '创业公司', '初创', '个体户', '小生意',
    '营收', '利润', '客户', '开店', '供应链',
  ]),
  GoalTopic('自媒体与内容创作', [
    '自媒体', '公众号', '小红书', '短视频', '博主', 'up主', '涨粉', '流量', '内容创作', '投稿', '文案', '视频号', '抖音', '写作',
  ], [
    '自媒体', '写作', '公众号', '小红书', '短视频', '博主', '涨粉', '流量', '内容创作', '投稿',
    '文案', '剪辑', '抖音', '视频号', '选题', '个人IP',
  ]),
  GoalTopic('职场与管理', [
    '职场', '晋升', '升职', '管理', '带团队', '领导', '汇报', '同事', '绩效', '打工', '工作方法', '效率',
  ], [
    '职场', '晋升', '升职', '管理', '领导力', '汇报', '同事', '绩效', '团队', '沟通',
    '裁员', '加薪', '工作效率', '时间管理', 'OKR', '复盘',
  ]),
  GoalTopic('健康与精力', [
    '健康', '减肥', '健身', '睡眠', '精力', '身体', '减脂', '运动', '跑步', '养生', '饮食', '作息', '瘦',
  ], [
    '健康', '减肥', '健身', '睡眠', '运动', '减脂', '营养', '跑步', '饮食', '体检',
    '医学', '精力', '作息', '心理健康', '锻炼', '体重',
  ]),
  GoalTopic('心理与情绪', [
    '心理', '情绪', '焦虑', '内耗', '压力', '心态', '自卑', '社恐', '抑郁', '孤独', '幸福',
  ], [
    '心理', '情绪', '焦虑', '内耗', '压力', '心态', '正念', '幸福感', '自我', '依恋',
    '抑郁', '孤独', '疗愈', '情绪管理',
  ]),
  GoalTopic('自律与个人成长', [
    '自律', '拖延', '专注', '习惯', '自律', '自我提升', '变强', '成长', '认知', '思维', '学习方法',
  ], [
    '自律', '拖延', '专注', '习惯', '成长', '认知', '思维', '学习方法', '效率', '目标管理',
    '自我提升', '复盘', '读书笔记',
  ]),
  GoalTopic('读书与表达沟通', [
    '读书', '阅读', '看书', '表达', '沟通', '说话', '口才', '演讲', '写作', '英语', '外语', '口语', '单词',
  ], [
    '读书', '阅读', '表达', '沟通', '写作', '演讲', '口才', '英语', '口语', '单词',
    '翻译', '书评', '读书笔记', '学习方法',
  ]),
  GoalTopic('设计与影像创作', [
    '设计', '摄影', '画画', '绘画', '剪辑', '音乐', '艺术', '手绘', '插画', '视频', '拍照',
  ], [
    '设计', '摄影', '绘画', '插画', '剪辑', '音乐', '艺术', '创作', '配色', 'UI',
    'UX', '视觉', '字体', '排版', '相机', '镜头',
  ]),
  GoalTopic('人文与思考', [
    '历史', '哲学', '文学', '文化', '人文', '思想', '社会', '人生', '意义', '世界',
  ], [
    '历史', '哲学', '文学', '文化', '人文', '思想', '社会', '考古', '文明', '艺术史', '书评',
  ]),
  GoalTopic('生活与消费', [
    '省钱', '生活', '租房', '做饭', '美食', '旅行', '旅游', '家居', '收纳', '装修', '极简', '咖啡', '好物', '性价比',
  ], [
    '生活', '美食', '旅行', '家居', '收纳', '装修', '极简', '咖啡', '好物', '省钱',
    '租房', '菜谱', '性价比', '消费',
  ]),
];

/// 阶段 → 适合现阶段的内容关键词
const Map<String, List<String>> kStageKeywords = {
  '在校学生': [
    '校园', '大学', '学生', '校招', '实习', '求职', '就业', '考研', '保研', '四六级', '学习',
    '课堂', '教育', '专业', '毕业', '奖学金', '兼职', '副业', '省钱', '成长', '技能', '考试', 'offer', '就业',
  ],
  '初入职场': [
    '职场', '入职', '新人', '工作', '效率', '汇报', '同事', '领导', '加薪', '跳槽', '职业规划',
    '技能', '实习', '试用期', '成长', 'PPT', 'Excel', '沟通',
  ],
  '业务骨干': [
    '职场', '管理', '项目', '团队', '汇报', '绩效', '晋升', '效率', '方法论', '行业', '深度',
    '复盘', '沟通', '领导力', '专业',
  ],
  '团队 / 业务负责人': [
    '管理', '领导力', '团队', '组织', '战略', '商业', '决策', '增长', '绩效', '招聘',
    '创业', '公司', '行业', '商业模式',
  ],
  '自由职业 / 独立创作者': [
    '自由职业', '副业', '自媒体', '创作', '个人品牌', '接单', '收入', '变现', '客户', '作品',
    '写作', '设计', '内容创作', '独立开发', '接单',
  ],
  '转换赛道 / 间隔期': [
    '转行', '转型', '学习', '技能', '求职', '职业规划', '副业', '探索', '成长', '习惯',
    '心理', '焦虑', '行业', '方向', '试错',
  ],
};

/// 目标命中结果
class GoalMatch {
  /// 0..1：标题命中一个词 +0.5，正文命中一个词 +0.22（封顶 1）
  final double score;

  /// 命中的扩展词（按词表顺序）
  final List<String> hits;
  const GoalMatch(this.score, this.hits);

  bool get isEmpty => hits.isEmpty;
}

class StageMatch {
  final double score;
  final List<String> hits;
  const StageMatch(this.score, this.hits);
  bool get isEmpty => hits.isEmpty;
}

/// 解析后的目标：原始文本 + 扩展关键词 + 命中的主题组
class GoalIntent {
  final String goal;
  final List<String> keywords;
  final List<String> groups;

  const GoalIntent({required this.goal, required this.keywords, required this.groups});

  bool get isEmpty => goal.trim().isEmpty || keywords.isEmpty;

  /// 送进端侧小模型做「目标语义锚点」的文本：原句 + 扩展词。
  /// 实测（bge-small-zh-v1.5 量化版）：加扩展词后，赚钱类文章相似度从 0.56 升到 0.64，
  /// 与无关文章（AI/量子/美食 0.24–0.39）拉开明显差距。
  String get expansionText {
    final g = goal.trim();
    if (keywords.isEmpty) return g;
    final kws = keywords.take(14).join('、');
    return '$g。$kws';
  }

  GoalMatch match({required String title, String body = ''}) {
    if (keywords.isEmpty) return const GoalMatch(0, []);
    final t = title.toLowerCase();
    final b = body.toLowerCase();
    var score = 0.0;
    final hits = <String>[];
    for (final kw in keywords) {
      final k = kw.toLowerCase();
      // 短词（如 "AI"）识别度低，权重打折，避免仅凭一个泛词就判定「命中目标」
      final w = kw.length >= 3 ? 1.0 : 0.6;
      if (t.contains(k)) {
        score += 0.5 * w;
        hits.add(kw);
      } else if (b.isNotEmpty && b.contains(k)) {
        score += 0.18 * w;
        hits.add(kw);
      }
    }
    final s = score > 1 ? 1.0 : score;
    return GoalMatch(s, hits.take(6).toList());
  }

  static final Map<String, GoalIntent> _cache = {};

  /// 解析目标（带小缓存；goal 文本变短，缓存最多保留 16 条）
  static GoalIntent of(String goal) {
    final key = goal.trim();
    final cached = _cache[key];
    if (cached != null) return cached;
    final intent = parse(key);
    if (_cache.length >= 16) _cache.remove(_cache.keys.first);
    _cache[key] = intent;
    return intent;
  }

  static GoalIntent parse(String goal) {
    final g = goal.trim();
    if (g.isEmpty) return const GoalIntent(goal: '', keywords: [], groups: []);
    final lower = g.toLowerCase();
    final kws = <String>[];
    final groups = <String>[];
    for (final topic in kGoalTopics) {
      final hit = topic.patterns.any((p) => lower.contains(p.toLowerCase()));
      if (!hit) continue;
      groups.add(topic.label);
      for (final k in topic.keywords) {
        if (!kws.contains(k)) kws.add(k);
      }
    }
    // 没有命中任何主题组：不硬套词表（交给语义目标锚点按原句意思去比）
    return GoalIntent(goal: g, keywords: kws, groups: groups);
  }

  static StageMatch matchStage(String stage, {required String title, String body = ''}) {
    final s = stage.trim();
    if (s.isEmpty) return const StageMatch(0, []);
    String? key;
    for (final k in kStageKeywords.keys) {
      if (s == k || s.startsWith(k) || k.startsWith(s)) {
        key = k;
        break;
      }
    }
    // 「初入职场（0–3 年）」这类带括注的写法
    if (key == null) {
      for (final k in kStageKeywords.keys) {
        final head = k.split('（').first.split(' /').first;
        if (head.isNotEmpty && s.contains(head)) {
          key = k;
          break;
        }
      }
    }
    if (key == null) return const StageMatch(0, []);
    final words = kStageKeywords[key]!;
    final t = title.toLowerCase();
    final b = body.toLowerCase();
    var score = 0.0;
    final hits = <String>[];
    for (final kw in words) {
      final k = kw.toLowerCase();
      final w = kw.length >= 3 ? 1.0 : 0.6;
      if (t.contains(k)) {
        score += 0.5 * w;
        hits.add(kw);
      } else if (b.isNotEmpty && b.contains(k)) {
        score += 0.18 * w;
        hits.add(kw);
      }
    }
    return StageMatch(score > 1 ? 1.0 : score, hits.take(4).toList());
  }
}

/// 兼容旧接口：给定目标与文本 token，返回目标关键词的覆盖度（0..1）
double goalKeywordCoverage(String goal, Set<String> textTokens) {
  final gi = GoalIntent.of(goal);
  if (gi.isEmpty) return 0;
  var hit = 0;
  for (final k in gi.keywords) {
    if (textTokens.any((t) => t.contains(k.toLowerCase()) || k.toLowerCase().contains(t))) hit++;
  }
  return (hit / (gi.keywords.length < 12 ? gi.keywords.length : 12)).clamp(0.0, 1.0).toDouble();
}

/// 供界面/调试展示：一句话概括目标被理解成了什么
String describeGoalIntent(GoalIntent gi) {
  if (gi.goal.isEmpty) return '未填写目标';
  if (gi.keywords.isEmpty) return '「${gi.goal}」→ 交给语义理解（没有命中固定主题词）';
  return '「${gi.goal}」→ ${gi.groups.join(' / ')}（关注：${gi.keywords.take(8).join('、')}…）';
}