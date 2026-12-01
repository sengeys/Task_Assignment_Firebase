// អេក្រង់ស្ថិតិការទៅធ្វើការ
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../core/khmer.dart';
import '../core/roles.dart';
import '../core/staff_avatar_color.dart';
import '../data/db.dart';
import '../state/app_state.dart';

// ---------------- Statistics ----------------
const _khMonths = [
  'មករា',
  'កុម្ភៈ',
  'មីនា',
  'មេសា',
  'ឧសភា',
  'មិថុនា',
  'កក្កដា',
  'សីហា',
  'កញ្ញា',
  'តុលា',
  'វិច្ឆិកា',
  'ធ្នូ'
];

enum StatPeriod { day, month, year, all }

enum StatSort { most, least, name }

enum StatParticipation { all, direct, indirect, sermon, precepts }

class _ChartPoint {
  const _ChartPoint(this.date, this.count);

  final DateTime date;
  final int count;
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  static const _sanghaFilter = '__sangha_group__';
  static const _vassaFilter = '__vassa_order__';

  StatPeriod period = StatPeriod.month;
  StatSort sort = StatSort.most; // ពេលចូលដំបូង: ច្រើនជាងគេមុន
  DateTime anchor = DateTime.now();
  String? roleFilter; // null = ទាំងអស់ (គ្រប់តួនាទី)
  StatParticipation participationFilter = StatParticipation.all;
  List<Map<String, dynamic>> rows = [];
  List<_ChartPoint> chartData = [];
  int taskCount = 0;
  bool loading = true;
  AppState? _listenedState;

  int _countFor(Map<String, dynamic> row) {
    return switch (participationFilter) {
      StatParticipation.all => row['c'] as int,
      StatParticipation.direct => row['direct_c'] as int,
      StatParticipation.indirect => row['indirect_c'] as int,
      StatParticipation.sermon => row['sermon_c'] as int,
      StatParticipation.precepts => row['precept_c'] as int,
    };
  }

  int _roleFilterCount(String? role) {
    if (role == null || role == _vassaFilter) return rows.length;
    if (role == _sanghaFilter) {
      return rows.where((row) => isSanghaRole(row['role'])).length;
    }
    return rows.where((row) => matchesRoleFilter(row['role'], role)).length;
  }

  String _roleFilterName(String role) => switch (role) {
        _sanghaFilter => 'គណៈសង្ឃ',
        _vassaFilter => 'វស្សា',
        _ => role,
      };

  Widget _roleFilterMenuItem({
    required String label,
    required int count,
    required bool selected,
  }) {
    final color = selected ? Theme.of(context).colorScheme.primary : null;
    return Row(
      children: [
        if (selected)
          Icon(Icons.check_circle_outline, size: 20, color: color)
        else
          const SizedBox(width: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
        Text('(${kh(count)})', style: TextStyle(color: color)),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    if (_listenedState != state) {
      _listenedState?.removeListener(_onAppStateChanged);
      _listenedState = state;
      state.addListener(_onAppStateChanged);
    }
  }

  @override
  void dispose() {
    _listenedState?.removeListener(_onAppStateChanged);
    super.dispose();
  }

  void _onAppStateChanged() => _load();

  (String?, String?) get range {
    final f = DateFormat('yyyy-MM-dd');
    switch (period) {
      case StatPeriod.day:
        final s = f.format(anchor);
        return (s, s);
      case StatPeriod.month:
        return (
          f.format(DateTime(anchor.year, anchor.month, 1)),
          f.format(DateTime(anchor.year, anchor.month + 1, 0))
        );
      case StatPeriod.year:
        return (
          f.format(DateTime(anchor.year, 1, 1)),
          f.format(DateTime(anchor.year, 12, 31))
        );
      case StatPeriod.all:
        return (null, null);
    }
  }

  String get label {
    switch (period) {
      case StatPeriod.day:
        return khDate(anchor);
      case StatPeriod.month:
        return 'ខែ${_khMonths[anchor.month - 1]} ឆ្នាំ${kh(anchor.year)}';
      case StatPeriod.year:
        return 'ឆ្នាំ ${kh(anchor.year)}';
      case StatPeriod.all:
        return 'ទាំងអស់';
    }
  }

  void _shift(int dir) {
    switch (period) {
      case StatPeriod.day:
        anchor = anchor.add(Duration(days: dir));
      case StatPeriod.month:
        anchor = DateTime(anchor.year, anchor.month + dir, 1);
      case StatPeriod.year:
        anchor = DateTime(anchor.year + dir, anchor.month, 1);
      case StatPeriod.all:
        return;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final r = range;
    final staff = await Db.all('staff');
    final histories = (await Db.all('task_history'))
        .where((record) => _withinRange(record['task_date'], r))
        .toList();
    final attendance = await _attendanceRecords();
    final historiesById = {
      for (final record in histories) record['id']: record,
    };
    final data = <Map<String, dynamic>>[];
    for (final person in staff) {
      final personAttendance = attendance.where((record) =>
          record['staff_id'] == person['id'] &&
          historiesById.containsKey(record['history_id']));
      final counts = {
        'c': 0,
        'direct_c': 0,
        'indirect_c': 0,
        'sermon_c': 0,
        'precept_c': 0,
      };
      for (final record in personAttendance) {
        counts['c'] = counts['c']! + 1;
        if (record['direct'] == 1) {
          counts['direct_c'] = counts['direct_c']! + 1;
        } else {
          counts['indirect_c'] = counts['indirect_c']! + 1;
        }
        if (record['sermon'] == 1) {
          counts['sermon_c'] = counts['sermon_c']! + 1;
        }
        if (record['precept'] == 1) {
          counts['precept_c'] = counts['precept_c']! + 1;
        }
      }
      data.add({
        'id': person['id'],
        'name': person['name'],
        'role': person['role'],
        'age': person['age'],
        ...counts,
      });
    }
    final chart = _loadChartData(histories);
    if (!mounted) return;
    setState(() {
      rows = data;
      taskCount = histories.length;
      chartData = chart;
      loading = false;
    });
  }

  bool _withinRange(Object? value, (String?, String?) dateRange) {
    if (value == null) return false;
    final taskDate = value.toString();
    return dateRange.$1 == null ||
        (taskDate.compareTo(dateRange.$1!) >= 0 &&
            taskDate.compareTo(dateRange.$2!) <= 0);
  }

  Future<List<Map<String, dynamic>>> _attendanceRecords() async {
    final merged = <String, Map<String, dynamic>>{};
    for (final entry in [
      for (final record in await Db.all('task_staff')) (record, 'direct'),
      for (final record in await Db.all('task_preachers')) (record, 'sermon'),
      for (final record in await Db.all('task_precept_givers'))
        (record, 'precept'),
    ]) {
      final record = entry.$1;
      final staffId = record['staff_id'];
      if (staffId is! int) continue;
      final historyId = record['history_id'];
      final key = '$historyId:$staffId';
      final attendance = merged.putIfAbsent(
        key,
        () => {
          'history_id': historyId,
          'staff_id': staffId,
          'staff_name': record['staff_name'],
          'direct': 0,
          'sermon': 0,
          'precept': 0,
        },
      );
      attendance[entry.$2] = 1;
    }
    return merged.values.toList();
  }

  List<_ChartPoint> _loadChartData(
    List<Map<String, dynamic>> histories,
  ) {
    final counts = <int, int>{};
    switch (period) {
      case StatPeriod.day:
        for (final record in histories) {
          final minute = record['start_min'];
          if (minute is int) {
            final hour = minute ~/ 60;
            counts[hour] = (counts[hour] ?? 0) + 1;
          }
        }
        return List.generate(
          24,
          (hour) => _ChartPoint(
            DateTime(anchor.year, anchor.month, anchor.day, hour),
            counts[hour] ?? 0,
          ),
        );
      case StatPeriod.month:
        for (final record in histories) {
          final taskDate = DateTime.tryParse(
            (record['task_date'] ?? '').toString(),
          );
          if (taskDate != null) {
            counts[taskDate.day] = (counts[taskDate.day] ?? 0) + 1;
          }
        }
        final days = DateTime(anchor.year, anchor.month + 1, 0).day;
        return List.generate(
          days,
          (index) => _ChartPoint(
            DateTime(anchor.year, anchor.month, index + 1),
            counts[index + 1] ?? 0,
          ),
        );
      case StatPeriod.year:
        for (final record in histories) {
          final taskDate = DateTime.tryParse(
            (record['task_date'] ?? '').toString(),
          );
          if (taskDate != null) {
            counts[taskDate.month] = (counts[taskDate.month] ?? 0) + 1;
          }
        }
        return List.generate(
          12,
          (index) => _ChartPoint(
            DateTime(anchor.year, index + 1),
            counts[index + 1] ?? 0,
          ),
        );
      case StatPeriod.all:
        if (histories.isEmpty) return [];
        final dates = histories
            .map((record) => DateTime.tryParse(
                  (record['task_date'] ?? '').toString(),
                ))
            .whereType<DateTime>()
            .toList()
          ..sort();
        if (dates.isEmpty) return [];
        final first = DateTime(dates.first.year, dates.first.month);
        final last = DateTime(dates.last.year, dates.last.month);
        for (final date in dates) {
          final key = date.year * 12 + date.month;
          counts[key] = (counts[key] ?? 0) + 1;
        }
        final monthCount =
            (last.year - first.year) * 12 + last.month - first.month + 1;
        return List.generate(
          monthCount,
          (index) {
            final date = DateTime(first.year, first.month + index);
            return _ChartPoint(
              date,
              counts[date.year * 12 + date.month] ?? 0,
            );
          },
        );
    }
  }

  Future<void> _showDetail(Map<String, dynamic> row) async {
    final r = range;
    final histories = {
      for (final record in await Db.all('task_history')) record['id']: record,
    };
    final d = (await _attendanceRecords()).where((record) {
      if (record['staff_id'] != row['id']) return false;
      final history = histories[record['history_id']];
      if (history == null || !_withinRange(history['task_date'], r)) {
        return false;
      }
      return switch (participationFilter) {
        StatParticipation.all => true,
        StatParticipation.direct => record['direct'] == 1,
        StatParticipation.indirect => record['direct'] == 0,
        StatParticipation.sermon => record['sermon'] == 1,
        StatParticipation.precepts => record['precept'] == 1,
      };
    }).map((record) {
      final history = histories[record['history_id']]!;
      return {
        'title': history['title'],
        'place': history['place'],
        'task_date': history['task_date'],
        'start_min': history['start_min'],
        'end_min': history['end_min'],
        'direct': record['direct'],
        'sermon': record['sermon'],
        'precept': record['precept'],
      };
    }).toList()
      ..sort((a, b) {
        final dateComparison = (b['task_date'] ?? '').toString().compareTo(
              (a['task_date'] ?? '').toString(),
            );
        if (dateComparison != 0) return dateComparison;
        return -_compareOptionalMinutes(a['start_min'], b['start_min']);
      });
    if (!mounted) return;
    String time(Map<String, dynamic> x) {
      final a = x['start_min'], b = x['end_min'];
      if (a == null || b == null) return '';
      return ' • ${khTime(TimeOfDay(hour: a ~/ 60, minute: a % 60))}';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, ctrl) => Column(
          children: [
            ListTile(
              title: Text('${formatStaffName(row)} — ${kh(d.length)} ដង',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(label),
            ),
            const Divider(height: 1),
            Expanded(
              child: d.isEmpty
                  ? const Center(child: Text('មិនមានប្រវត្តិការទៅបុណ្យ'))
                  : ListView.builder(
                      controller: ctrl,
                      itemCount: d.length,
                      itemBuilder: (_, i) {
                        final place = (d[i]['place'] ?? '').toString();
                        final labels = [
                          if (d[i]['direct'] == 1) 'ផ្ទាល់',
                          if (d[i]['sermon'] == 1) 'ទេសនា',
                          if (d[i]['precept'] == 1) 'ប្រទានសីល',
                        ];
                        return ListTile(
                          dense: true,
                          title: Text(
                              '${d[i]['title']}${place.isEmpty ? '' : ' • នៅ $place'}'
                              '${labels.isEmpty ? '' : ' (${labels.join(' • ')})'}'),
                          subtitle: Text(
                              'ថ្ងៃ${khDate(DateTime.parse(d[i]['task_date'] as String))}${time(d[i])}'),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  int _compareOptionalMinutes(Object? left, Object? right) {
    if (left is! int) return right is! int ? 0 : 1;
    if (right is! int) return -1;
    return left.compareTo(right);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final roles = appState.roles;
    final filterRoles = [
      _sanghaFilter,
      ...roles.where((role) => !isSanghaRole(role)),
    ];
    var list = rows
        .where((x) =>
            roleFilter == null ||
            roleFilter == _vassaFilter ||
            (roleFilter == _sanghaFilter
                ? isSanghaRole(x['role'])
                : matchesRoleFilter(x['role'], roleFilter)))
        .where((x) =>
            participationFilter == StatParticipation.all || _countFor(x) > 0)
        .toList();
    if (roleFilter == _vassaFilter) {
      list.sort(compareStaffByVassa);
    } else {
      switch (sort) {
        case StatSort.most:
          list.sort((a, b) {
            final c = _countFor(b).compareTo(_countFor(a));
            return c != 0
                ? c
                : (a['name'] as String).compareTo(b['name'] as String);
          });
        case StatSort.least:
          list.sort((a, b) {
            final c = _countFor(a).compareTo(_countFor(b));
            return c != 0
                ? c
                : (a['name'] as String).compareTo(b['name'] as String);
          });
        case StatSort.name:
          list.sort(compareStaff);
      }
    }
    final total = list.fold<int>(0, (s, x) => s + _countFor(x));
    final maxC =
        list.fold<int>(0, (s, x) => _countFor(x) > s ? _countFor(x) : s);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ស្ថិតិការទៅបុណ្យ'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'ត្រងតាមតួនាទី',
            icon: const Icon(Icons.filter_list),
            onSelected: (value) => setState(
              () => roleFilter = value.isEmpty ? null : value,
            ),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: '',
                child: _roleFilterMenuItem(
                  label: 'ទាំងអស់',
                  count: _roleFilterCount(null),
                  selected: roleFilter == null,
                ),
              ),
              for (final role in filterRoles)
                PopupMenuItem(
                  value: role,
                  child: _roleFilterMenuItem(
                    label: _roleFilterName(role),
                    count: _roleFilterCount(role),
                    selected: roleFilter == role,
                  ),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: _vassaFilter,
                child: _roleFilterMenuItem(
                  label: 'វស្សា',
                  count: _roleFilterCount(_vassaFilter),
                  selected: roleFilter == _vassaFilter,
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: SegmentedButton<StatPeriod>(
                segments: const [
                  ButtonSegment(
                      value: StatPeriod.day, label: Text('ប្រចាំថ្ងៃ')),
                  ButtonSegment(
                      value: StatPeriod.month, label: Text('ប្រចាំខែ')),
                  ButtonSegment(
                      value: StatPeriod.year, label: Text('ប្រចាំឆ្នាំ')),
                  ButtonSegment(value: StatPeriod.all, label: Text('ទាំងអស់')),
                ],
                selected: {period},
                onSelectionChanged: (v) {
                  period = v.first;
                  _load();
                },
              ),
            ),
            if (period == StatPeriod.all)
              SizedBox(
                height: 48,
                child: Center(
                  child: Text(label, style: const TextStyle(fontSize: 16)),
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => _shift(-1)),
                  TextButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: anchor,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2100));
                      if (d != null) {
                        anchor = d;
                        _load();
                      }
                    },
                    child: Text(label, style: const TextStyle(fontSize: 16)),
                  ),
                  IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => _shift(1)),
                ],
              ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(children: [
                      Text(kh(taskCount),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const Text('ចំនួនបុណ្យ (សរុប)'),
                    ]),
                    Column(children: [
                      Text(kh(total),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const Text('ចំនួនអ្នកទៅបុណ្យ (សរុប)'),
                    ]),
                  ],
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  height: 240,
                  child: SfCartesianChart(
                    title: ChartTitle(text: 'និន្នាការចំនួនបុណ្យ'),
                    tooltipBehavior: TooltipBehavior(enable: true),
                    primaryXAxis: DateTimeAxis(
                      dateFormat: DateFormat(switch (period) {
                        StatPeriod.day => 'HH:mm',
                        StatPeriod.month => 'd/M',
                        StatPeriod.year => 'MMM',
                        StatPeriod.all => 'MM/yy',
                      }),
                      intervalType: switch (period) {
                        StatPeriod.day => DateTimeIntervalType.hours,
                        StatPeriod.month => DateTimeIntervalType.days,
                        StatPeriod.year ||
                        StatPeriod.all =>
                          DateTimeIntervalType.months,
                      },
                      interval: switch (period) {
                        StatPeriod.day => 3,
                        StatPeriod.month => 5,
                        StatPeriod.year => 2,
                        StatPeriod.all => null,
                      },
                    ),
                    primaryYAxis: NumericAxis(minimum: 0),
                    series: <SplineAreaSeries<_ChartPoint, DateTime>>[
                      SplineAreaSeries<_ChartPoint, DateTime>(
                        dataSource: chartData,
                        xValueMapper: (point, _) => point.date,
                        yValueMapper: (point, _) => point.count,
                        name: 'ចំនួនបុណ្យ',
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.25),
                        borderColor: Theme.of(context).colorScheme.primary,
                        borderWidth: 2,
                        markerSettings: const MarkerSettings(isVisible: true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final e in {
                    StatSort.most: 'ច្រើនជាងគេ',
                    StatSort.least: 'តិចជាងគេ',
                    StatSort.name: 'តាមតួនាទី',
                  }.entries)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: ChoiceChip(
                          label: Text(e.value),
                          selected: sort == e.key,
                          onSelected: (_) => setState(() => sort = e.key)),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final entry in <(StatParticipation, String)>[
                    (StatParticipation.all, 'ទាំងអស់'),
                    (StatParticipation.direct, 'ផ្ទាល់'),
                    (StatParticipation.indirect, 'មិនផ្ទាល់'),
                    (StatParticipation.sermon, 'ទេសនា'),
                    (StatParticipation.precepts, 'ប្រទានសីល'),
                  ])
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: participationFilter == entry.$1,
                        onSelected: (_) =>
                            setState(() => participationFilter = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (list.isEmpty)
              const Center(child: Text('គ្មានទិន្នន័យ'))
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final x = list[i];
                  final c = _countFor(x);
                  final isTop = roleFilter != _vassaFilter &&
                      sort == StatSort.most &&
                      i == 0 &&
                      c > 0;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: staffAvatarColor(x['id'] as int),
                      foregroundColor: Colors.white,
                      child: isTop
                          ? Icon(
                              Icons.emoji_events,
                              color: Colors.white,
                            )
                          : Text(
                              kh(i + 1),
                              style: const TextStyle(fontSize: 14),
                            ),
                    ),
                    title: Text(formatStaffName(x),
                        style: const TextStyle(
                            color: Colors.black87, fontSize: 14)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: LinearProgressIndicator(
                        value: maxC == 0 ? 0 : c / maxC,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    trailing: Text('${kh(c)} ដង',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    onTap: () => _showDetail(x),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
