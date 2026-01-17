import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';

import '../providers/app_provider.dart';
import '../models/daily_record.dart';
import '../services/date_helper.dart';
import '../theme/app_theme.dart';

/// 統計画面 - ルーティン達成率の推移を表示
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _selectedPeriod = 7; // デフォルト: 1週間
  List<DailyRecord> _records = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final provider = context.read<AppProvider>();
    final end = DateTime.now();
    final start = end.subtract(Duration(days: _selectedPeriod - 1));

    _records = await provider.getRecordsInRange(start, end);

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('統計')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 期間選択
                  _buildPeriodSelector(),
                  const SizedBox(height: 24),

                  // 全体サマリー
                  _buildOverallSummary(),
                  const SizedBox(height: 24),

                  // 達成率グラフ
                  _buildCompletionRateChart(),
                  const SizedBox(height: 24),

                  // 履歴リスト
                  _buildHistoryList(),
                ],
              ),
            ),
    );
  }

  Widget _buildPeriodSelector() {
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
                selected: {_selectedPeriod},
                onSelectionChanged: (selection) {
                  setState(() {
                    _selectedPeriod = selection.first;
                  });
                  _loadData();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallSummary() {
    final provider = context.read<AppProvider>();
    final routines = provider.allRoutines;

    int totalCompleted = 0;
    int totalExpected = 0;

    for (final record in _records) {
      totalCompleted += record.completedRoutineIds.length;
      // その日のルーティン数を概算
      totalExpected += routines.where((r) => r.isActive).length ~/ 2 + 1;
    }

    final overallRate = totalExpected > 0
        ? (totalCompleted / totalExpected * 100).clamp(0.0, 100.0)
        : 0.0;

    final daysWithRecords = _records.length;
    final streakDays = _calculateStreak();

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

  int _calculateStreak() {
    if (_records.isEmpty) return 0;

    // 日付でソート（新しい順）
    final sortedRecords = List<DailyRecord>.from(_records)
      ..sort((a, b) => b.date.compareTo(a.date));

    int streak = 0;
    DateTime? expectedDate = DateTime.now();

    for (final record in sortedRecords) {
      if (expectedDate != null &&
          DateHelper.isSameDay(record.date, expectedDate)) {
        if (record.completedRoutineIds.isNotEmpty) {
          streak++;
          expectedDate = expectedDate.subtract(const Duration(days: 1));
        } else {
          break;
        }
      } else if (expectedDate != null && record.date.isBefore(expectedDate)) {
        // 日が飛んでいる場合はストリーク終了
        break;
      }
    }

    return streak;
  }

  Widget _buildCompletionRateChart() {
    final chartData = _buildChartData();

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
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: _selectedPeriod > 14 ? 7 : 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= chartData.length) {
                            return const SizedBox.shrink();
                          }
                          final date = DateTime.now().subtract(
                            Duration(days: chartData.length - 1 - index),
                          );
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
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: (chartData.length - 1).toDouble(),
                  minY: 0,
                  maxY: 100,
                  lineBarsData: [
                    LineChartBarData(
                      spots: chartData,
                      isCurved: true,
                      color: AppTheme.primaryColor,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: _selectedPeriod <= 14,
                        getDotPainter: (spot, percent, barData, index) {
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
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _buildChartData() {
    final provider = context.read<AppProvider>();
    final routines = provider.allRoutines;
    final spots = <FlSpot>[];

    for (int i = 0; i < _selectedPeriod; i++) {
      final date = DateTime.now().subtract(
        Duration(days: _selectedPeriod - 1 - i),
      );
      final record = _records.firstWhere(
        (r) => DateHelper.isSameDay(r.date, date),
        orElse: () => DailyRecord(date: date, completedRoutineIds: []),
      );

      final expectedCount = routines.where((r) => r.isActive).length;
      final completedCount = record.completedRoutineIds.length;
      final rate = expectedCount > 0
          ? (completedCount / expectedCount * 100).clamp(0.0, 100.0)
          : 0.0;

      spots.add(FlSpot(i.toDouble(), rate));
    }

    return spots;
  }

  Widget _buildHistoryList() {
    if (_records.isEmpty) {
      return const SizedBox.shrink();
    }

    // 日付でソート（新しい順）
    final sortedRecords = List<DailyRecord>.from(_records)
      ..sort((a, b) => b.date.compareTo(a.date));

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
                  '記録履歴',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedRecords.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final record = sortedRecords[index];
              return _buildHistoryItem(record);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(DailyRecord record) {
    final provider = context.read<AppProvider>();
    final routines = provider.allRoutines;
    final expectedCount = routines.where((r) => r.isActive).length;
    final completedCount = record.completedRoutineIds.length;
    final rate = expectedCount > 0
        ? (completedCount / expectedCount * 100).clamp(0.0, 100.0)
        : 0.0;

    return ListTile(
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: _getRateColor(rate).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            '${rate.toInt()}%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _getRateColor(rate),
            ),
          ),
        ),
      ),
      title: Text(DateHelper.formatDate(record.date)),
      subtitle: Text(
        '$completedCount件達成',
        style: const TextStyle(color: AppTheme.textSecondary),
      ),
      trailing: record.diary != null && record.diary!.isNotEmpty
          ? const Icon(Icons.note, color: AppTheme.textHint)
          : null,
      onTap: () => _showRecordDetail(record),
    );
  }

  Color _getRateColor(double rate) {
    if (rate >= 80) return AppTheme.success;
    if (rate >= 50) return AppTheme.primaryColor;
    if (rate >= 30) return AppTheme.warning;
    return AppTheme.error;
  }

  void _showRecordDetail(DailyRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: scrollController,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                DateHelper.formatDate(record.date),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '達成したルーティン: ${record.completedRoutineIds.length}件',
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              if (record.diary != null && record.diary!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  '日記',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(record.diary!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
