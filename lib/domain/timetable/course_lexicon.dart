/// 课程名词库：常见大学课程名。
///
/// 课表截图里的文字是「课名 + 地点」挤在一起的，光看标点分不开
/// （`信息检索@综合教学1号楼综351`、`高等代/数A1/@综合/教学1…`）。
/// 有了词库就能反过来切：先在整块文字里找已知课名，剩下的当地点。
///
/// 词库覆盖公共必修、数理化生、计算机、电子电气、机械材料土木、
/// 经管文法、艺术设计、医学农林、教育心理与通识课，共约 500 条。
/// 命不中就退回原来的启发式切分，所以这里只要求「常见课名尽量全」，
/// 不要求穷尽——漏掉的名字照样能识别，只是切得没那么准。
const List<String> courseNames = [
  // ── 公共必修 / 思政 ──
  '习近平新时代中国特色社会主义思想概论',
  '毛泽东思想和中国特色社会主义理论体系概论',
  '马克思主义基本原理',
  '中国近现代史纲要',
  '思想道德与法治',
  '思想道德修养与法律基础',
  '形势与政策',
  '军事理论',
  '军事技能',
  '大学生心理健康教育',
  '心理健康教育',
  '大学生职业生涯规划',
  '职业生涯规划',
  '就业指导',
  '创新创业基础',
  '创新创业教育',
  '劳动教育',
  '国家安全教育',
  '中华民族共同体概论',
  '大学英语',
  '大学俄语',
  '大学日语',
  '大学体育',
  '体育一基础',
  '体育二基础',
  '体育三基础',
  '体育四基础',
  '体育舞蹈',
  '体育俱乐部',
  '健美操',
  '太极拳',
  '游泳',
  '建筑艺术',
  '计算与人工智能基础',
  '大学计算机基础',
  '计算机基础',
  '信息技术基础',
  '程序设计基础',
  '大学语文',
  '高等数学',
  '线性代数',
  '概率论与数理统计',
  '大学物理',
  '大学物理实验',
  '大学化学',
  '大学化学实验',
  '普通物理',
  '普通化学',

  // ── 数学 ──
  '数学分析',
  '高等代数',
  '解析几何',
  '常微分方程',
  '偏微分方程',
  '复变函数与积分变换',
  '复变函数',
  '实变函数',
  '泛函分析',
  '抽象代数',
  '近世代数',
  '微分几何',
  '拓扑学',
  '概率论',
  '数理统计',
  '随机过程',
  '数值分析',
  '计算方法',
  '运筹学',
  '图论',
  '组合数学',
  '数学建模',
  '数学物理方法',
  '数学物理方程',
  '离散数学',
  '初等数论',
  '应用统计',
  '多元统计分析',
  '时间序列分析',
  '高等几何',

  // ── 物理 / 天文 ──
  '理论力学',
  '电动力学',
  '量子力学',
  '热力学与统计物理',
  '统计物理',
  '固体物理',
  '原子物理',
  '光学',
  '电磁学',
  '力学',
  '近代物理实验',
  '计算物理',
  '天体物理',
  '天文学导论',

  // ── 化学 / 化工 ──
  '无机化学',
  '有机化学',
  '分析化学',
  '物理化学',
  '结构化学',
  '仪器分析',
  '化工原理',
  '化工热力学',
  '化学反应工程',
  '化工设计',
  '高分子化学',
  '高分子物理',
  '精细化工',
  '催化原理',
  '电化学',
  '化学工程与工艺',
  '应用化学',
  '环境化学',
  '有机化学实验',
  '无机化学实验',
  '分析化学实验',
  '物理化学实验',

  // ── 生物 / 医学 ──
  '生物化学',
  '分子生物学',
  '细胞生物学',
  '遗传学',
  '微生物学',
  '免疫学',
  '生理学',
  '解剖学',
  '系统解剖学',
  '组织学与胚胎学',
  '病理学',
  '病理生理学',
  '药理学',
  '诊断学',
  '内科学',
  '外科学',
  '妇产科学',
  '儿科学',
  '神经病学',
  '精神病学',
  '预防医学',
  '流行病学',
  '卫生统计学',
  '护理学基础',
  '内科护理学',
  '外科护理学',
  '中医基础理论',
  '中药学',
  '方剂学',
  '针灸学',
  '生物信息学',
  '基因工程',
  '细胞工程',
  '发酵工程',
  '酶工程',
  '生态学',
  '植物学',
  '动物学',
  '生物统计',
  '医学统计学',

  // ── 计算机 / 软件 ──
  '数据结构',
  '算法设计与分析',
  '计算机组成原理',
  '操作系统',
  '计算机网络',
  '数据库原理',
  '数据库系统概论',
  '数据库系统原理',
  '软件工程',
  '编译原理',
  '计算机图形学',
  '数字图像处理',
  '计算机视觉',
  '人工智能导论',
  '人工智能',
  '机器学习',
  '深度学习',
  '自然语言处理',
  '数据挖掘',
  '大数据技术',
  '大数据分析',
  '云计算',
  '物联网导论',
  '区块链技术',
  '信息安全导论',
  '密码学',
  '网络空间安全',
  '软件测试',
  '人机交互',
  '数字逻辑',
  '数字电路',
  '模拟电路',
  '电路分析',
  '电子技术基础',
  '微机原理与接口技术',
  '嵌入式系统',
  '单片机原理',
  '计算机体系结构',
  '并行计算',
  '编程语言原理',
  '形式语言与自动机',
  'C语言程序设计',
  'C++程序设计',
  'Java程序设计',
  'Python程序设计',
  'Web前端开发',
  '移动应用开发',
  '软件工程实践',
  '计算机英语',
  '计算机导论',
  '数值计算方法',
  '编译技术',
  '数据库技术',
  '操作系统实验',
  '计算机网络实验',
  '数据科学导论',
  '数据可视化',
  '推荐系统',
  '模式识别',
  '强化学习',
  '知识图谱',
  '计算机图形学实验',

  // ── 电子 / 电气 / 通信 ──
  '信号与系统',
  '数字信号处理',
  '通信原理',
  '通信电子线路',
  '电磁场与电磁波',
  '高频电子线路',
  '微波技术',
  '天线原理',
  '电力电子技术',
  '电机学',
  '电力系统分析',
  '自动控制原理',
  '现代控制理论',
  '过程控制',
  '运动控制',
  '电气控制与PLC',
  '供配电技术',
  '高电压技术',
  '电力系统继电保护',
  '传感器与检测技术',
  '检测技术',
  '单片机原理与应用',
  '电路理论',
  '模拟电子技术',
  '数字电子技术',
  '电磁兼容',
  '通信网络',
  '光电子技术',
  '电子工艺实习',

  // ── 机械 / 材料 / 土木 / 建筑 ──
  '工程制图',
  '机械制图',
  '机械原理',
  '机械设计',
  '机械制造技术基础',
  '机械工程材料',
  '材料力学',
  '材料科学基础',
  '材料成型',
  '焊接技术',
  '工程材料',
  '金属材料学',
  '热加工',
  '金工实习',
  '工程力学',
  '结构力学',
  '弹性力学',
  '流体力学',
  '工程热力学',
  '传热学',
  '流体机械',
  '液压与气压传动',
  '数控技术',
  '模具设计',
  '汽车构造',
  '汽车理论',
  '工程测量',
  '土木工程材料',
  '混凝土结构',
  '钢结构',
  '土力学',
  '基础工程',
  '房屋建筑学',
  '建筑施工技术',
  '桥梁工程',
  '道路勘测设计',
  '工程管理',
  '工程造价',
  '招投标与合同管理',
  '建筑构造',
  '建筑设备',
  '建筑设计',
  '建筑物理',
  '城市规划原理',
  '景观设计',
  '室内设计',
  '工程经济学',
  '岩土工程',
  '水力学',
  '水工建筑物',

  // ── 经济 / 管理 ──
  '微观经济学',
  '宏观经济学',
  '政治经济学',
  '计量经济学',
  '统计学',
  '会计学原理',
  '会计学',
  '财务会计',
  '管理会计',
  '成本会计',
  '审计学',
  '财务管理',
  '公司理财',
  '货币银行学',
  '国际金融',
  '金融市场学',
  '投资学',
  '证券投资学',
  '保险学',
  '财政学',
  '税收学',
  '国际贸易',
  '国际经济学',
  '管理学原理',
  '管理学',
  '组织行为学',
  '人力资源管理',
  '市场营销学',
  '市场营销',
  '消费者行为学',
  '战略管理',
  '运营管理',
  '生产运作管理',
  '供应链管理',
  '物流管理',
  '项目管理',
  '管理信息系统',
  '电子商务',
  '创业管理',
  '商法',
  '经济法',
  '管理统计学',
  '商务英语',
  '会计信息系统',
  '国际贸易实务',
  '国际商务',
  '投资组合管理',
  '商业银行经营管理',
  '企业战略管理',

  // ── 文法 / 新闻 / 外语 ──
  '法理学',
  '宪法学',
  '中国法制史',
  '民法',
  '民法学',
  '刑法',
  '刑法学',
  '民事诉讼法',
  '刑事诉讼法',
  '行政法与行政诉讼法',
  '商法总论',
  '国际法',
  '国际私法',
  '国际经济法',
  '知识产权法',
  '环境与资源保护法',
  '劳动与社会保障法',
  '法律职业伦理',
  '证据法学',
  '现代汉语',
  '古代汉语',
  '语言学概论',
  '中国古代文学',
  '中国现当代文学',
  '外国文学',
  '文学概论',
  '比较文学',
  '新闻学概论',
  '传播学概论',
  '新闻采访与写作',
  '编辑学',
  '广告学',
  '广播电视概论',
  '网络与新媒体',
  '影视艺术概论',
  '媒介经营与管理',
  '英语听力',
  '英语口语',
  '英语写作',
  '英语阅读',
  '综合英语',
  '高级英语',
  '英美文学',
  '翻译理论与实践',
  '英语语言学',
  '第二外语',
  '日语',
  '德语',
  '法语',
  '俄语',
  '西班牙语',
  '韩语',
  '跨文化交际',
  '应用文写作',
  '秘书学',
  '社会学概论',
  '社会工作概论',
  '政治学原理',
  '国际政治',
  '公共政策分析',
  '行政管理学',
  '公共事业管理',
  '社会保障学',

  // ── 艺术 / 设计 ──
  '素描',
  '色彩',
  '设计素描',
  '设计色彩',
  '平面构成',
  '色彩构成',
  '立体构成',
  '设计基础',
  '艺术概论',
  '工业设计专业导论',
  '产品思维与视觉艺术',
  '产品设计',
  '人机工程学',
  '设计方法学',
  '模型制作',
  '效果图表现',
  '计算机辅助设计',
  '视觉传达设计',
  '环境设计',
  '服装设计',
  '服装结构设计',
  '服装工艺',
  '摄影基础',
  '中国画',
  '油画',
  '版画',
  '书法',
  '雕塑',
  '陶艺',
  '音乐基础',
  '视唱练耳',
  '乐理',
  '舞蹈基础',
  '舞台表演',
  '戏剧表演',
  '影视摄影',
  '动画原理',
  '数字媒体艺术',
  '交互设计',
  '用户体验设计',
  '界面设计',
  '品牌设计',
  '包装设计',
  '展示设计',
  '园林设计',
  '中外美术史',
  '中外设计史',
  '建筑史',

  // ── 教育 / 心理 ──
  '教育学原理',
  '教育心理学',
  '中外教育史',
  '课程与教学论',
  '教育研究方法',
  '教育技术学',
  '心理咨询与治疗',
  '普通心理学',
  '发展心理学',
  '实验心理学',
  '心理统计学',
  '社会心理学',
  '认知心理学',
  '人格心理学',
  '变态心理学',
  '心理测量学',
  '教师职业道德',
  '学科教学论',
  '现代教育技术',
  '教育哲学',
  '教育社会学',
  '学前教育学',
  '特殊教育概论',

  // ── 农林 / 食品 / 环境 / 地学 ──
  '植物生理学',
  '土壤学',
  '作物栽培学',
  '植物保护',
  '畜牧学',
  '兽医病理学',
  '食品化学',
  '食品微生物学',
  '食品工程原理',
  '食品安全学',
  '营养学',
  '食品分析',
  '农产品加工',
  '环境工程原理',
  '水污染控制工程',
  '大气污染控制工程',
  '固体废物处理与处置',
  '环境监测',
  '环境影响评价',
  '环境微生物学',
  '生态修复',
  '地质学基础',
  '地球科学概论',
  '气象学',
  '海洋科学导论',
  '水文学',
  '水资源管理',
  '林业概论',
  '园林植物',
  '农业经济学',

  // ── 通识 / 实践 ──
  '中国传统文化',
  '西方文化概论',
  '世界文明史',
  '科技史',
  '美学原理',
  '逻辑学',
  '伦理学',
  '哲学导论',
  '西方哲学史',
  '中国哲学史',
  '马克思主义哲学',
  '经济学原理',
  '管理学概论',
  '艺术鉴赏',
  '音乐鉴赏',
  '美术鉴赏',
  '影视鉴赏',
  '戏剧鉴赏',
  '书法鉴赏',
  '舞蹈鉴赏',
  '信息检索',
  '文献检索',
  '学术写作',
  '科研伦理',
  '论文写作',
  '专业导论',
  '学科前沿',
  '生产实习',
  '认识实习',
  '毕业实习',
  '毕业论文',
  '毕业设计',
  '课程设计',
  '社会实践',
  '志愿服务',
  '军训',
];

/// 词库命中结果。
class CourseMatch {
  const CourseMatch({required this.name, required this.consumed});

  /// 词库里那条规范课名。
  final String name;

  /// 从原文开头一共吃掉了多少个字符（含 `A1`、`（上）` 这类课号后缀）。
  final int consumed;
}

/// 课名词库的匹配器。
///
/// 只做两件事：
/// 1. [matchPrefix]：整块文字**开头**是不是某门已知课，吃掉多长；
/// 2. [complete]：被课表 App 用省略号截断的课名，按前缀补全。
///
/// 两条都要求「唯一命中」，宁可退回原算法，也不硬猜。
class CourseLexicon {
  const CourseLexicon._();

  /// 长名优先，避免「大学物理」抢在「大学物理实验」前面。
  static final List<String> _sorted = List<String>.of(courseNames)
    ..sort((a, b) => b.length.compareTo(a.length));

  /// 课名后面允许跟的课号后缀：A1 / 3 / （上） / A（上） / Ⅰ。
  static final RegExp _code = RegExp(r'^(?:[A-Za-z]\d{0,2}|\d{1,2})');
  static final RegExp _paren = RegExp(r'^(?:（[^）]{1,4}）|\([^)]{1,4}\))');
  static final RegExp _roman = RegExp(r'^[\u2160-\u217F]');

  static String _suffixOf(String rest) {
    var out = '';
    final code = _code.firstMatch(rest);
    if (code != null) {
      out += code.group(0)!;
      rest = rest.substring(code.group(0)!.length);
    }
    final paren = _paren.firstMatch(rest);
    if (paren != null) {
      out += paren.group(0)!;
      rest = rest.substring(paren.group(0)!.length);
    }
    final roman = _roman.firstMatch(rest);
    if (roman != null) out += roman.group(0)!;
    return out;
  }

  /// 原文开头若是一整条已知课名，返回课名与吃掉的长度。
  static CourseMatch? matchPrefix(String text) {
    final t = text.trim();
    if (t.length < 2) return null;
    for (final name in _sorted) {
      if (!t.startsWith(name)) continue;
      final rest = t.substring(name.length);
      final suffix = _suffixOf(rest);
      return CourseMatch(name: name, consumed: name.length + suffix.length);
    }
    return null;
  }

  /// 被省略号截断的课名补全：`习近平新时代中国特` → 全名。
  ///
  /// 只有「词库里恰好一条以它开头」才补，避免把一门没见过的课改坏。
  static String? complete(String fragment) {
    final f = fragment.trim();
    if (f.length < 3) return null;
    String? hit;
    for (final name in _sorted) {
      if (name == f) return name;
      if (!name.startsWith(f)) continue;
      if (hit != null && hit != name) return null;
      hit = name;
    }
    return hit;
  }

  /// 整段文字是不是就等于某条课名（允许带课号后缀）。
  static String? exact(String text) {
    final m = matchPrefix(text);
    if (m == null) return null;
    return m.consumed == text.trim().length ? text.trim() : null;
  }

  /// 课号里的字（一/二/三、上/下、A/B）不参与纠错：
  /// 「体育一基础」和「体育四基础」只差一个字，但它们是两门课，不是认错。
  static const _variants = '一二三四五六七八九十上下前后ABabⅠⅡⅢⅣ1234';

  /// 纠一个字的 OCR 误认：`数学分新A1` → `数学分析A1`、`窩等代数A1` → `高等代数A1`。
  ///
  /// 只改「整段长度刚好对上」且**只差一个字**的，宁可不改也不乱猜；
  /// 首字认错很常见（`窩`←`高`），但要求后面的字全中。
  static String? correct(String text) {
    final t = text.trim();
    if (t.length < 4) return null;
    for (final name in _sorted) {
      if (name.length < 4 || name.length > t.length) continue;
      var diffs = 0;
      var at = -1;
      for (var i = 0; i < name.length; i++) {
        if (t[i] == name[i]) continue;
        if (_variants.contains(t[i]) && _variants.contains(name[i])) {
          diffs = 2;
          break;
        }
        diffs++;
        at = i;
        if (diffs > 1) break;
      }
      if (diffs != 1) continue;
      // 首字错可以接受，但后面至少还要对上三个字
      if (at < 2 && name.length - at < 4) continue;
      final suffix = _suffixOf(t.substring(name.length));
      if (name.length + suffix.length != t.length) continue;
      return name + suffix;
    }
    return null;
  }

  static bool contains(String name) => courseNames.contains(name);

  /// 全部课名（长的在前），给碎片合并按前缀找候选课名用。
  static final List<String> names = _sorted;

  /// 结尾这些字符可能是课号（`A1`、`3`、`（上）`、`Ⅰ`），模糊匹配前先剥掉。
  static final RegExp _tailChar = RegExp(r'[A-Za-z0-9（）()一二三四五六七八九十上下ⅠⅡⅢⅣ]');

  /// 把 `数学分新A1` 拆成（`数学分新`, `A1`）。
  static (String, String) _splitTail(String t) {
    var cut = t.length;
    while (cut > t.length - 3 && cut > 0 && _tailChar.hasMatch(t[cut - 1])) {
      cut--;
    }
    return (t.substring(0, cut), t.substring(cut));
  }

  /// 编辑距离（插入 / 删除 / 替换），超过 [limit] 就提前退出。
  static int _distance(String a, String b, int limit) {
    if ((a.length - b.length).abs() > limit) return limit + 1;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    var cur = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      cur[0] = i;
      var rowMin = cur[0];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var v = prev[j - 1] + cost;
        if (prev[j] + 1 < v) v = prev[j] + 1;
        if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
        cur[j] = v;
        if (v < rowMin) rowMin = v;
      }
      // 这一行已经全都超过上限，后面只会更远
      if (rowMin > limit) return limit + 1;
      final tmp = prev;
      prev = cur;
      cur = tmp;
    }
    return prev[b.length];
  }

  /// 两段文字的不同之处是否只落在课号字上（`体育一基础` / `体育四基础` 是两门课）。
  static bool _variantOnlyDiff(String a, String b) {
    if (a.length != b.length) return false;
    var diffs = 0;
    for (var i = 0; i < a.length; i++) {
      if (a[i] == b[i]) continue;
      if (!_variants.contains(a[i]) || !_variants.contains(b[i])) return false;
      diffs++;
    }
    return diffs > 0;
  }

  /// 词库模糊匹配：认错两个字以内的课名，找词库里最接近的那一条。
  ///
  /// 只在「唯一最佳」时才认（有并列候选就放弃），也只在长度接近的候选里找，
  /// 免得把没见过的课名硬纠成一门常见课。找不到返回 null。
  static String? fuzzy(String text) {
    final t = text.trim();
    if (t.length < 4) return null;
    // 已经是词库里的课名（带课号也算）就别动：第二遍会剥尾巴再比，
    // 遇到「体育四基础」这种正确课名会被剥成「体育四基」再纠回自己。
    final known = matchPrefix(t);
    if (known != null && known.consumed == t.length) return null;
    final (base, tail) = _splitTail(t);
    if (base.length < 3) return null;

    // 第一遍：整段当课名比（允许课号后缀已经剥掉）
    final whole = _bestName(base, tail);
    if (whole != null) return whole;

    // 第二遍：结尾多挂了 1~3 个字（「计算与人工智能基霍A机房」的「机房」、
    // 上一块的房号尾巴）。剥掉尾巴再比，命中的课名把尾巴丢掉。
    for (var cut = 1; cut <= 3; cut++) {
      final head = base.substring(0, base.length - cut);
      if (head.length < 4) break;
      final hit = _bestName(head, '');
      if (hit != null) return hit;
    }
    return null;
  }

  /// 在词库里找与 [base] 最接近、且唯一的一条课名。
  static String? _bestName(String base, String tail) {
    final limit = base.length >= 8 ? 3 : (base.length >= 6 ? 2 : 1);
    String? best;
    var bestD = limit + 1;
    var tie = false;
    for (final name in _sorted) {
      if (name.length < 4) continue;
      if ((name.length - base.length).abs() > 1) continue;
      final d = _distance(base, name, limit);
      if (d > limit) continue;
      if (d < bestD) {
        bestD = d;
        best = name;
        tie = false;
      } else if (d == bestD) {
        tie = true;
      }
    }
    if (best == null || bestD == 0 || tie) return null;
    if (_variantOnlyDiff(base, best)) return null;
    return best + tail;
  }
}
