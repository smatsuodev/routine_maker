import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../model/daily_record.dart';
import '../../model/routine.dart';
import '../../service/date_service.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../providers/dependency_providers.dart';

/// 統計画面 - ルーティン達成率の推移を表示
class StatsScreen extends HookConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPeriod = useState(7);
    final records = useState<List<DailyRecord>>([]);
    final isLoading = useState(true);

    Future<void> loadData() async {
      isLoading.value = true;
      final statsUsecase = ref.read(statsUsecaseProvider);
      final end = DateTime.now();
      final start = end.subtract(Duration(days: selectedPeriod.value - 1));
      records.value = await statsUsecase.getRecordsInRange(start, end);
      isLoading.value = false;
    }

    useEffect(() {
      loadData();
      return null;
    }, [selectedPeriod.value]);

    final allRoutinesAsync = ref.watch(allRoutinesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('統計')),
      body: isLoading.value
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadData,
              child: allRoutinesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('エラー: $e')),
                data: (routines) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildPeriodSelector(selectedPeriod),
                    const SizedBox(height: 24),
                    _buildOverallSummary(records.value, routines, ref),
                    const SizedBox(height: 24),
                    _buildCompletionRateChart(
                      records.value,
                      routines,
                      selectedPeriod.value,
                      ref,
                    ),
                    const SizedBox(height: 24),
                    _buildHistoryList(records.value),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPeriodSelector(ValueNotifier<int> selectedPeriod) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.date_range, color: AppTheme.primaryColor),
            const SizedBox(width: 12),
            const Text('期間:', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(width: 12),
            Expanded(
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 7, label: Text('1週間')),
                  ButtonSegment(value: 14, label: Text('2週間')),
                  ButtonSegment(value: 30, label: Text('1ヶ月')),
                ],
                selected: {selectedPeriod.value},
                onSelectionChanged: (selection) {
                  selectedPeriod.value = selection.first;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallSummary(
    List<DailyRecord> records,
    List<Routine> routines,
    WidgetRef ref,
  ) {
    final statsUsecase = ref.read(statsUsecaseProvider);

    int totalCompleted = 0;
    int totalExpected = 0;

    for (final record in records) {
      totalCompleted += record.completedRoutineIds.length;
      final activeRoutines = routines.where((r) => r.isActive).length;
      totalExpected += activeRoutines > 0 ? activeRoutines : 1;
    }

    final overallRate = totalExpected > 0
        ? (totalCompleted / totalExpected * 100).clamp(0.0, 100.0)
        : 0.0;

    final daysWithRecords = records.length;
    final streakDays = statsUsecase.calculateStreak(records);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '概要',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    icon: Icons.percent,
                    label: '平均達成率',
                    value: '${overallRate.toStringAsFixed(0)}%',
                    color: AppTheme.primaryColor,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    icon: Icons.event_available,
                    label: '記録日数',
                    value: '$daysWithRecords日',
                    color: AppTheme.success,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    icon: Icons.local_fire_department,
                    label: '連続達成',
                    value: '$streakDays日',
                    color: AppTheme.accentColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildCompletionRateChart(
    List<DailyRecord> records,
    List<Routine> routines,
    int periodDays,
    WidgetRef ref,
  ) {
    final statsUsecase = ref.read(statsUsecaseProvider);
    final chartData = statsUsecase.buildChartData(
      records,
      routines,
      periodDays,
    );

    if (chartData.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(Icons.bar_chart, size: 48, color: AppTheme.textHint),
              const SizedBox(height: 12),
              const Text(
                'まだデータがありません',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < chartData.length; i++) {
      spots.add(FlSpot(i.toDouble(), chartData[i].completionRate));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.show_chart, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  '達成率の推移',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.shade200,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 25,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}%',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: (periodDays / 7).ceilToDouble(),
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= chartData.length) {
                            return const SizedBox();
                          }
                          final date = chartData[index].date;
                          return Text(
                            '${date.month}/${date.day}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: AppTheme.primaryColor,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, bar, index) {
                          return FlDotCirclePainter(
                            radius: 4,
                            color: Colors.white,
                            strokeWidth: 2,
                            strokeColor: AppTheme.primaryColor,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                  minY: 0,
                  maxY: 100,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList(List<DailyRecord> records) {
    if (records.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.history, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  '履歴',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: records.length > 10 ? 10 : records.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final record = records[index];
              return ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: record.completedRoutineIds.isNotEmpty
                        ? AppTheme.success.withValues(alpha: 0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    record.completedRoutineIds.isNotEmpty
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: record.completedRoutineIds.isNotEmpty
                        ? AppTheme.success
                        : AppTheme.textHint,
                  ),
                ),
                title: Text(DateService.formatDate(record.date)),
                subtitle: Text(
                  '${record.completedRoutineIds.length}件達成',
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                trailing: record.diary != null && record.diary!.isNotEmpty
                    ? const Icon(Icons.edit_note, color: AppTheme.textHint)
                    : null,
              );
            },
          ),
        ],
      ),
    );
  }
}
