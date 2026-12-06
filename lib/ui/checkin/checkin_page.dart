import 'package:flutter/material.dart';

import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../page_header.dart';
import '../theme.dart';

class CheckinPage extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  const CheckinPage({super.key, required this.store, required this.notifier});

  @override
  State<CheckinPage> createState() => _CheckinPageState();
}

class _CheckinPageState extends State<CheckinPage> {
  late int _year;
  late int _month;
  Set<String> _checked = const {};
  int _streak = 0;
  int _totalChecked = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final checked = await widget.store.checkinsInMonth(_year, _month);
    final streak = await widget.store.currentStreak();
    final total = await widget.store.totalCheckins();
    setState(() {
      _checked = checked;
      _streak = streak;
      _totalChecked = total;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final todayStr = _fmt(now);
    final hasCheckedToday = _checked.contains(todayStr);

    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.notifier,
        builder: (_, _) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: PageHeader(
                    title: '学习打卡',
                    meta: '本月已打卡 ${_checked.length} 天',
                    trailing: IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: _load,
                      tooltip: '刷新',
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: _buildStats(colorScheme, hasCheckedToday),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildMonthHeader(colorScheme),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: _loading
                      ? const Center(
                          child: SizedBox(
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : _buildCalendar(colorScheme, now),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStats(ColorScheme colorScheme, bool hasCheckedToday) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppInk.fire, AppInk.fireDeep],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppInk.fire.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(
                '连续学习 ',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$_streak',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
              Text(
                ' 天',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (hasCheckedToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '今日已打卡',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else
                GestureDetector(
                  onTap: () async {
                    final now = DateTime.now();
                    await widget.store.checkin(_fmt(now));
                    await _load();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '立即打卡',
                      style: TextStyle(
                        color: AppInk.fireDeep,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '累计打卡 $_totalChecked 天',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthHeader(ColorScheme colorScheme) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            setState(() {
              if (_month == 1) {
                _month = 12;
                _year--;
              } else {
                _month--;
              }
              _load();
            });
          },
        ),
        Expanded(
          child: Text(
            '$_year 年 $_month 月',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () {
            setState(() {
              if (_month == 12) {
                _month = 1;
                _year++;
              } else {
                _month++;
              }
              _load();
            });
          },
        ),
      ],
    );
  }

  Widget _buildCalendar(ColorScheme colorScheme, DateTime today) {
    const weekDays = ['一', '二', '三', '四', '五', '六', '日'];
    final firstDay = DateTime(_year, _month, 1);
    // 周一为 0（Flutter 周一是 1，所以减 2 + 7) % 7）
    final firstWeekday = (firstDay.weekday - 2 + 7) % 7;
    final daysInMonth = DateTime(_year, _month + 1, 0).day;

    // 构建日期格子
    final cells = <Widget>[];

    // 星期表头
    for (final w in weekDays) {
      cells.add(
        Center(
          child: Text(
            w,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.outline,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    // 前置空白
    for (var i = 0; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }

    // 每一天
    for (var d = 1; d <= daysInMonth; d++) {
      final dateStr = _fmt(DateTime(_year, _month, d));
      final isToday =
          today.year == _year && today.month == _month && today.day == d;
      final isChecked = _checked.contains(dateStr);
      final isPast = DateTime(
        _year,
        _month,
        d,
      ).isBefore(DateTime(today.year, today.month, today.day));

      cells.add(
        _DayCell(
          day: d,
          isToday: isToday,
          isChecked: isChecked,
          isPast: isPast,
          colorScheme: colorScheme,
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: cells,
    );
  }

  String _fmt(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final bool isToday;
  final bool isChecked;
  final bool isPast;
  final ColorScheme colorScheme;

  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isChecked,
    required this.isPast,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final bg = isChecked
        ? (isDark ? colorScheme.tertiary : AppInk.fire)
        : isToday
        ? colorScheme.primaryContainer
        : Colors.transparent;

    final fg = isChecked
        ? Colors.white
        : isToday
        ? colorScheme.onPrimaryContainer
        : isPast
        ? colorScheme.outline
        : colorScheme.onSurface;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: isToday && !isChecked
            ? Border.all(color: colorScheme.primary, width: 1.5)
            : null,
      ),
      child: Center(
        child: isChecked
            ? Icon(Icons.local_fire_department, size: 16, color: fg)
            : Text(
                '$day',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isToday || isChecked
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: fg,
                ),
              ),
      ),
    );
  }
}
