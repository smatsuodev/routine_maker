import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../models/routine.dart';
import '../theme/app_theme.dart';
import 'routine_edit_screen.dart';

/// ルーティン一覧・設定画面
class RoutineListScreen extends StatefulWidget {
  const RoutineListScreen({super.key});

  @override
  State<RoutineListScreen> createState() => _RoutineListScreenState();
}

class _RoutineListScreenState extends State<RoutineListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ルーティン設定'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.work_outline), text: '平日'),
            Tab(icon: Icon(Icons.weekend_outlined), text: '休日'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _RoutineListTab(dayType: DayType.weekday),
          _RoutineListTab(dayType: DayType.holiday),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addRoutine(context),
        icon: const Icon(Icons.add),
        label: const Text('ルーティンを追加'),
      ),
    );
  }

  void _addRoutine(BuildContext context) {
    final dayType = _tabController.index == 0
        ? DayType.weekday
        : DayType.holiday;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RoutineEditScreen(initialDayType: dayType),
      ),
    );
  }
}

class _RoutineListTab extends StatelessWidget {
  final DayType dayType;

  const _RoutineListTab({required this.dayType});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final routines = dayType == DayType.weekday
            ? provider.weekdayRoutines
            : provider.holidayRoutines;

        if (routines.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  dayType == DayType.weekday
                      ? Icons.work_off_outlined
                      : Icons.weekend_outlined,
                  size: 80,
                  color: AppTheme.textHint,
                ),
                const SizedBox(height: 16),
                Text(
                  '${dayType == DayType.weekday ? '平日' : '休日'}のルーティンがありません',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '下のボタンから追加してください',
                  style: TextStyle(color: AppTheme.textHint, fontSize: 14),
                ),
              ],
            ),
          );
        }

        return ReorderableListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: routines.length,
          onReorder: (oldIndex, newIndex) {
            // 並び替えのロジック（将来的に実装）
          },
          itemBuilder: (context, index) {
            final routine = routines[index];
            return _buildRoutineItem(context, routine, provider);
          },
        );
      },
    );
  }

  Widget _buildRoutineItem(
    BuildContext context,
    Routine routine,
    AppProvider provider,
  ) {
    return Dismissible(
      key: Key('routine_${routine.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('削除の確認'),
            content: Text('「${routine.title}」を削除しますか？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('キャンセル'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppTheme.error),
                child: const Text('削除'),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        if (routine.id != null) {
          provider.deleteRoutine(routine.id!);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('「${routine.title}」を削除しました'),
              action: SnackBarAction(
                label: '元に戻す',
                onPressed: () {
                  // Undo機能（将来的に実装）
                },
              ),
            ),
          );
        }
      },
      child: Card(
        key: Key('routine_card_${routine.id}'),
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: routine.isActive
                  ? AppTheme.primaryColor.withValues(alpha: 0.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  routine.timeString,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: routine.isActive
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondary,
                  ),
                ),
                if (routine.notifyMinutesBefore > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.notifications_outlined,
                        size: 12,
                        color: routine.isActive
                            ? AppTheme.primaryColor
                            : AppTheme.textHint,
                      ),
                      Text(
                        '${routine.notifyMinutesBefore}分前',
                        style: TextStyle(
                          fontSize: 10,
                          color: routine.isActive
                              ? AppTheme.primaryColor
                              : AppTheme.textHint,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          title: Text(
            routine.title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: routine.isActive
                  ? AppTheme.textPrimary
                  : AppTheme.textSecondary,
              decoration: routine.isActive ? null : TextDecoration.lineThrough,
            ),
          ),
          subtitle:
              routine.description != null && routine.description!.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    routine.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              : null,
          trailing: Switch(
            value: routine.isActive,
            onChanged: (value) {
              provider.updateRoutine(routine.copyWith(isActive: value));
            },
            activeColor: AppTheme.primaryColor,
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RoutineEditScreen(routine: routine),
              ),
            );
          },
        ),
      ),
    );
  }
}
