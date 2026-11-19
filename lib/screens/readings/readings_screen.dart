import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/readings/readings_bloc.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_styles.dart';
import '../../core/widgets/reading_list_item.dart';
import '../../models/meter_reading.dart';
import '../../models/utility_type.dart';
import 'add_reading_screen.dart';

/// Екран списку показників лічильників з інтеграцією ReadingsBloc.
///
/// Демонструє:
/// - Використання BlocBuilder для реактивного оновлення UI (Вимога 3)
/// - ListView.builder для відображення великих списків (Вимога 2.1)
/// - Фільтрацію та сортування через BLoC (Вимога 2)
/// - Персистентне збереження через SharedPreferences (Вимога 4)
class ReadingsScreen extends StatelessWidget {
  const ReadingsScreen({super.key});

  void _openAddScreen(BuildContext context) async {
    final result = await Navigator.of(context).push<MeterReading>(
      MaterialPageRoute(
        builder: (context) => const AddReadingScreen(),
      ),
    );
    if (result != null && context.mounted) {
      // Відправляємо подію до ReadingsBloc
      context.read<ReadingsBloc>().add(ReadingAdded(result));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Новий показник успішно додано!'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  void _openEditScreen(BuildContext context, MeterReading reading) async {
    final result = await Navigator.of(context).push<MeterReading>(
      MaterialPageRoute(
        builder: (context) => AddReadingScreen(readingToEdit: reading),
      ),
    );
    if (result != null && context.mounted) {
      context.read<ReadingsBloc>().add(ReadingUpdated(result));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Показник успішно оновлено!'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  void _confirmDelete(BuildContext context, MeterReading reading) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppStyles.radiusXl),
          title: const Text('Видалення показника'),
          content: Text(
            'Ви дійсно бажаєте видалити запис: ${reading.type.displayName} '
            '(${reading.formattedValue} ${reading.type.unit}) '
            'за ${reading.formattedDate}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // Відправляємо подію видалення до BLoC
                context.read<ReadingsBloc>().add(ReadingDeleted(reading.id));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Запис видалено!'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              },
              child: const Text('Видалити'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<ReadingsBloc, ReadingsState>(
        builder: (context, state) {
          if (state is ReadingsLoading || state is ReadingsInitial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is ReadingsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 48, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text(
                    state.message,
                    style: const TextStyle(color: AppColors.error),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<ReadingsBloc>().add(ReadingsLoaded()),
                    child: const Text('Спробувати знову'),
                  ),
                ],
              ),
            );
          }

          final success = state as ReadingsSuccess;

          return SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Рядок фільтрів та пошуку
                    _buildSearchAndFilter(context, success),
                    const SizedBox(height: 16),

                    // Список показників
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: AppStyles.radiusXl,
                        border: Border.all(
                            color: AppColors.border, width: 1.2),
                        boxShadow: AppStyles.softShadow,
                      ),
                      child: success.filteredReadings.isEmpty
                          ? _buildEmptyState(success.filterQuery)
                          : _buildReadingsList(context, success),
                    ),
                    const SizedBox(height: 80), // відступ для FAB
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddScreen(context),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  /// Панель пошуку та сортування
  Widget _buildSearchAndFilter(BuildContext context, ReadingsSuccess state) {
    return Column(
      children: [
        // Поле пошуку
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppStyles.radiusLg,
            border: Border.all(color: AppColors.border, width: 1.2),
            boxShadow: AppStyles.softShadow,
          ),
          child: TextField(
            onChanged: (val) {
              context
                  .read<ReadingsBloc>()
                  .add(ReadingsFilterChanged(val.trim()));
            },
            decoration: InputDecoration(
              hintText:
                  'Пошук за послугою (Вода, Світло, Газ) або датою...',
              hintStyle: const TextStyle(
                  fontSize: 14, color: AppColors.textLight),
              prefixIcon: const Icon(Icons.search,
                  color: AppColors.textSecondary),
              suffixIcon: state.filterQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        context
                            .read<ReadingsBloc>()
                            .add(ReadingsFilterChanged(''));
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Фільтр за типом (горизонтальний скрол)
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _SortChip(
                label: 'Усі',
                isSelected: state.sortBy == ReadingsSortBy.dateDesc ||
                    state.sortBy == ReadingsSortBy.dateAsc,
                onTap: () => context
                    .read<ReadingsBloc>()
                    .add(ReadingsSortChanged(ReadingsSortBy.dateDesc)),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: '💧 Вода',
                isSelected: state.sortBy == ReadingsSortBy.typeWater,
                onTap: () => context
                    .read<ReadingsBloc>()
                    .add(ReadingsSortChanged(ReadingsSortBy.typeWater)),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: '⚡ Електрика',
                isSelected: state.sortBy == ReadingsSortBy.typeElec,
                onTap: () => context
                    .read<ReadingsBloc>()
                    .add(ReadingsSortChanged(ReadingsSortBy.typeElec)),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: '🔥 Газ',
                isSelected: state.sortBy == ReadingsSortBy.typeGas,
                onTap: () => context
                    .read<ReadingsBloc>()
                    .add(ReadingsSortChanged(ReadingsSortBy.typeGas)),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: '📅 Старіші',
                isSelected: state.sortBy == ReadingsSortBy.dateAsc,
                onTap: () => context
                    .read<ReadingsBloc>()
                    .add(ReadingsSortChanged(ReadingsSortBy.dateAsc)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Список показників з ListView.builder (Вимога 2.1 — Лаб. 5)
  Widget _buildReadingsList(BuildContext context, ReadingsSuccess state) {
    // ListView.builder — ліниво створює елементи лише в зоні видимості
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.filteredReadings.length,
      itemBuilder: (context, index) {
        final reading = state.filteredReadings[index];
        // Додаємо роздільник між елементами (окрім останнього)
        return Column(
          children: [
            ReadingListItem(
              reading: reading,
              showActions: true,
              onEdit: () => _openEditScreen(context, reading),
              onDelete: () => _confirmDelete(context, reading),
            ),
            if (index < state.filteredReadings.length - 1)
              const Divider(height: 1, color: AppColors.divider),
          ],
        );
      },
    );
  }

  /// Порожній стан
  Widget _buildEmptyState(String query) {
    return Padding(
      padding: const EdgeInsets.all(48.0),
      child: Center(
        child: Column(
          children: [
            Icon(
              query.isEmpty ? Icons.speed_outlined : Icons.search_off,
              size: 48,
              color: AppColors.textLight,
            ),
            const SizedBox(height: 12),
            Text(
              query.isEmpty
                  ? 'Показників не знайдено.\nДодайте перший запис!'
                  : 'За запитом "$query"\nнічого не знайдено.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip для фільтрації/сортування показників
class _SortChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight:
                isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
