import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/db/app_database.dart';
import '../../domain/timetable/course_parser.dart';
import '../../domain/timetable/period_times.dart';
import '../../domain/timetable/timetable_importer.dart';

/// 我的课表：导入一次，之后由程序判断「今天有没有体育课、在哪上」。
///
/// 识别一定不会全对（截图来自各家教务 App，字号和配色都不一样），所以流程是
/// 「识别 → 逐条改 → 保存」，而不是「识别完直接信」。改的成本远低于手打。
class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key});

  @override
  ConsumerState<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends ConsumerState<TimetablePage> {
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final slots = ref.watch(scheduleSlotsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的课表'),
        actions: [
          IconButton(
            tooltip: '清空课表',
            onPressed: _busy ? null : _clear,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: slots.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('读取课表失败：${e.runtimeType}')),
        data: (rows) => rows.isEmpty ? _empty(context) : _list(context, rows),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _import,
        icon: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add_photo_alternate_outlined),
        label: Text(_busy ? '识别中…' : '导入课表截图'),
      ),
      bottomNavigationBar: _error == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
    );
  }

  Widget _empty(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_month_outlined,
                size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text('还没有课表', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '从教务 App 截一张课程表，这里识别出上课时间和地点，'
              '之后就能自动判断今天有没有体育课。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : _import,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('选一张课表截图'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<ScheduleSlot> rows) {
    final theme = Theme.of(context);
    final byDay = <int, List<ScheduleSlot>>{};
    for (final r in rows) {
      byDay.putIfAbsent(r.weekday, () => []).add(r);
    }
    final days = byDay.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        for (final day in days) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(_weekdayLabel(day), style: theme.textTheme.titleSmall),
          ),
          for (final s in byDay[day]!)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                title: Text(s.title),
                subtitle: Text(
                  '${_hm(s.startMin)}–${_hm(s.endMin)}'
                  '${(s.locationText ?? '').isEmpty ? '' : ' · ${s.locationText}'}'
                  '${s.activity.name == 'pe' ? ' · 体育' : ''}',
                ),
                trailing: IconButton(
                  tooltip: '删除',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () async {
                    await ref.read(scheduleRepositoryProvider).remove(s.id);
                    ref.invalidate(scheduleSlotsProvider);
                    ref.invalidate(outfitDeckProvider);
                  },
                ),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _import() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    TimetableImporter? importer;
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();

      importer = TimetableImporter();
      final scan = await importer.scan(bytes);
      if (!mounted) return;
      if (!scan.gridFound) {
        setState(() => _error = '没找到课表格子：这张图可能不是课程表，或者截得太窄。');
        return;
      }
      if (scan.courses.isEmpty) {
        setState(() => _error = '认出了格子，但没读出课程名。可以换一张更清晰的截图。');
        return;
      }

      final edited = await Navigator.of(context).push<List<ParsedCourse>>(
        MaterialPageRoute(builder: (_) => _ReviewPage(initial: scan.courses)),
      );
      if (edited == null || edited.isEmpty) return;

      final repo = ref.read(scheduleRepositoryProvider);
      await repo.replaceAll(edited);
      ref.invalidate(scheduleSlotsProvider);
      ref.invalidate(outfitDeckProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已保存 ${edited.length} 门课')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = '识别失败：$e');
    } finally {
      await importer?.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空课表？'),
        content: const Text('清空后就只能靠首页手动选体育课了。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('清空')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(scheduleRepositoryProvider).clear();
    ref.invalidate(scheduleSlotsProvider);
    ref.invalidate(outfitDeckProvider);
  }
}

/// 识别结果确认页：逐条可改，改完一次性替换整张课表。
class _ReviewPage extends StatefulWidget {
  const _ReviewPage({required this.initial});

  final List<ParsedCourse> initial;

  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _Row {
  _Row(ParsedCourse c)
      : weekday = c.weekday,
        from = _periodOf(c.startMin),
        to = _periodOf(c.endMin),
        title = TextEditingController(text: c.title),
        location = TextEditingController(text: c.location);

  int weekday;
  int from;
  int to;
  final TextEditingController title;
  final TextEditingController location;

  void dispose() {
    title.dispose();
    location.dispose();
  }
}

/// 分钟 → 节次：落在哪一节里就是哪一节，落在两节之间取最近的一节。
int _periodOf(int minutes) {
  final list = kDefaultPeriodTimes;
  for (final p in list) {
    if (minutes >= p.startMin - 8 && minutes <= p.endMin + 8) return p.index;
  }
  var best = list.first.index;
  var dist = double.infinity;
  for (final p in list) {
    final d = (p.startMin - minutes).abs().toDouble();
    if (d < dist) {
      dist = d;
      best = p.index;
    }
  }
  return best;
}

class _ReviewPageState extends State<_ReviewPage> {
  late final List<_Row> _rows = widget.initial.map(_Row.new).toList();

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('确认课表'),
        actions: [
          TextButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
        itemCount: _rows.length + 1,
        itemBuilder: (context, i) {
          if (i == _rows.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _rows.add(_Row(const ParsedCourse(
                    weekday: 1,
                    startMin: 8 * 60,
                    endMin: 8 * 60 + 45,
                    title: '',
                  )));
                }),
                icon: const Icon(Icons.add),
                label: const Text('加一门课'),
              ),
            );
          }
          final r = _rows[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButton<int>(
                          value: r.weekday,
                          isDense: true,
                          items: [
                            for (var d = 1; d <= 7; d++)
                              DropdownMenuItem(value: d, child: Text(_weekdayLabel(d))),
                          ],
                          onChanged: (v) => setState(() => r.weekday = v ?? r.weekday),
                        ),
                      ),
                      Text('第', style: theme.textTheme.bodySmall),
                      DropdownButton<int>(
                        value: r.from,
                        isDense: true,
                        items: [
                          for (final p in kDefaultPeriodTimes)
                            DropdownMenuItem(value: p.index, child: Text('${p.index}')),
                        ],
                        onChanged: (v) => setState(() {
                          r.from = v ?? r.from;
                          if (r.to < r.from) r.to = r.from;
                        }),
                      ),
                      Text('–', style: theme.textTheme.bodySmall),
                      DropdownButton<int>(
                        value: r.to,
                        isDense: true,
                        items: [
                          for (final p in kDefaultPeriodTimes)
                            if (p.index >= r.from)
                              DropdownMenuItem(value: p.index, child: Text('${p.index}')),
                        ],
                        onChanged: (v) => setState(() => r.to = v ?? r.to),
                      ),
                      Text('节', style: theme.textTheme.bodySmall),
                      const Spacer(),
                      IconButton(
                        tooltip: '删掉这条',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => _rows.removeAt(i)),
                      ),
                    ],
                  ),
                  TextField(
                    controller: r.title,
                    decoration: const InputDecoration(
                      labelText: '课程',
                      isDense: true,
                    ),
                  ),
                  TextField(
                    controller: r.location,
                    decoration: const InputDecoration(
                      labelText: '地点（体育课写操场或体育馆，用来判断室内外）',
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _save() {
    final out = <ParsedCourse>[];
    for (final r in _rows) {
      final title = r.title.text.trim();
      if (title.isEmpty) continue;
      final from = kDefaultPeriodTimes.firstWhere((p) => p.index == r.from);
      final to = kDefaultPeriodTimes.firstWhere((p) => p.index == r.to);
      out.add(ParsedCourse(
        weekday: r.weekday,
        startMin: from.startMin,
        endMin: to.endMin,
        title: title,
        location: r.location.text.trim(),
      ));
    }
    Navigator.of(context).pop(out);
  }
}

String _weekdayLabel(int d) => switch (d) {
      1 => '周一',
      2 => '周二',
      3 => '周三',
      4 => '周四',
      5 => '周五',
      6 => '周六',
      7 => '周日',
      _ => '周$d',
    };

String _hm(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
