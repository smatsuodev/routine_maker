import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../model/routine.dart';
import '../../model/day_type.dart';
import '../../service/date_service.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';

/// ホーム画面 - 今日のルーティン一覧を表示
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todaysRoutinesAsync = ref.watch(todaysRoutinesProvider);
    final todaysDayTypeAsync = ref.watch(todaysDayTypeProvider);
    final todaysRecordAsync = ref.watch(todaysRecordProvider);

    return todaysRoutinesAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) =>
          Scaffold(body: Center(child: Text('エラー: $error'))),
      data: (todaysRoutines) {
        final isHoliday = todaysDayTypeAsync.maybeWhen(
          data: (type) => type == DayType.holiday,
          orElse: () => false,
        );
        final todaysRecord = todaysRecordAsync.maybeWhen(
          data: (record) => record,
          orElse: () => null,
        );
        final completedIds = todaysRecord?.completedRoutineIds ?? [];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Metro'),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isHoliday
                      ? AppTheme.holidayColor.withValues(alpha: 0.2)
                      : AppTheme.weekdayColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isHoliday ? '休日' : '平日',
                  style: TextStyle(
                    color: isHoliday
                        ? AppTheme.holidayColor
                        : AppTheme.weekdayColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(todaysRoutinesProvider);
              ref.invalidate(todaysRecordProvider);
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildDateHeader()),
                SliverToBoxAdapter(
                  child: _buildProgressCard(todaysRoutines, completedIds),
                ),
                if (todaysRoutines.isEmpty)
                  SliverFillRemaining(
                    child: _buildEmptyState(context, isHoliday),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final routine = todaysRoutines[index];
                        final isCompleted = completedIds.contains(routine.id);
                        return _RoutineCard(
                          routine: routine,
                          isCompleted: isCompleted,
                          completedIds: completedIds,
                          todaysRecord: todaysRecord,
                        );
                      }, childCount: todaysRoutines.length),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDateHeader() {
    final now = DateTime.now();
    return Container(
      padding: const EdgeInsets.all(16),
      child: Text(
        DateService.formatDate(now),
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    List<Routine> todaysRoutines,
    List<int> completedIds,
  ) {
    final completedCount = completedIds.length;
    final totalCount = todaysRoutines.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '今日の達成状況',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '$completedCount / $totalCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                      strokeWidth: 6,
                    ),
                    Center(
                      child: Text(
                        '${(progress * 100).toInt()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (totalCount > 0 && completedCount == totalCount)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.celebration, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    '素晴らしい！すべて達成しました！',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isHoliday) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_note_outlined, size: 80, color: AppTheme.textHint),
          const SizedBox(height: 16),
          Text(
            isHoliday ? '休日のルーティンがありません' : '平日のルーティンがありません',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            '「ルーティン」タブから追加してください',
            style: TextStyle(color: AppTheme.textHint, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _RoutineCard extends ConsumerWidget {
  final Routine routine;
  final bool isCompleted;
  final List<int> completedIds;
  final dynamic todaysRecord;

  const _RoutineCard({
    required this.routine,
    required this.isCompleted,
    required this.completedIds,
    required this.todaysRecord,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final routineTime = DateTime(
      now.year,
      now.month,
      now.day,
      routine.hour,
      routine.minute,
    );
    final isPast = now.isAfter(routineTime);
    final isCurrent =
        now.isAfter(routineTime.subtract(const Duration(minutes: 30))) &&
        now.isBefore(routineTime.add(const Duration(minutes: 30)));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isCurrent && !isCompleted
            ? const BorderSide(color: AppTheme.accentColor, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _toggleCompletion(ref),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 60,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppTheme.success.withValues(alpha: 0.1)
                      : (isPast
                            ? AppTheme.error.withValues(alpha: 0.1)
                            : AppTheme.primaryColor.withValues(alpha: 0.1)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  routine.timeString,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isCompleted
                        ? AppTheme.success
                        : (isPast ? AppTheme.error : AppTheme.primaryColor),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isCompleted
                            ? AppTheme.textSecondary
                            : AppTheme.textPrimary,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (routine.description != null &&
                        routine.description!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          routine.description!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted ? AppTheme.success : Colors.grey.shade200,
                ),
                child: Icon(
                  isCompleted ? Icons.check : Icons.circle_outlined,
                  color: isCompleted ? Colors.white : Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleCompletion(WidgetRef ref) {
    final currentIds = completedIds.toList();

    if (isCompleted) {
      currentIds.remove(routine.id);
    } else {
      if (routine.id != null && !currentIds.contains(routine.id)) {
        currentIds.add(routine.id!);
      }
    }

    ref
        .read(appNotifierProvider.notifier)
        .saveTodaysRecord(
          completedRoutineIds: currentIds,
          diary: todaysRecord?.diary,
        );
  }
}
