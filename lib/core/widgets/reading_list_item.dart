import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../../models/meter_reading.dart';
import '../../models/utility_type.dart';
import 'cached_media_image.dart';

class ReadingListItem extends StatelessWidget {
  final MeterReading reading;
  final double? tariffPrice;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showActions;

  const ReadingListItem({
    super.key,
    required this.reading,
    this.tariffPrice,
    this.onEdit,
    this.onDelete,
    this.showActions = false,
  });

  void _showAttachmentPreview(BuildContext context) {
    if (reading.attachmentUrl == null) return;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(reading.attachmentName ?? 'Вкладене фото лічильника'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440, maxHeight: 380),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedMediaImage(
              imageUrl: reading.attachmentUrl!,
              fit: BoxFit.contain,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Закрити'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTariff = tariffPrice ?? reading.type.defaultTariff;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
      child: Row(
        children: [
          Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              color: reading.type.backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              reading.type.icon,
              color: reading.type.color,
              size: 22.0,
            ),
          ),
          const SizedBox(width: 16.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${reading.type.displayName} — ${reading.formattedValue} ${reading.type.unit}',
                  style: const TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4.0),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      reading.formattedDate,
                      style: const TextStyle(
                        fontSize: 13.0,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.0,
                        vertical: 2.0,
                      ),
                      decoration: BoxDecoration(
                        color: reading.type.backgroundColor,
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      child: Text(
                        '${effectiveTariff.toStringAsFixed(2)} ₴/${reading.type.unit}',
                        style: TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w600,
                          color: reading.type.color,
                        ),
                      ),
                    ),
                    if (reading.attachmentUrl != null &&
                        reading.attachmentUrl!.isNotEmpty)
                      InkWell(
                        onTap: () => _showAttachmentPreview(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.0,
                            vertical: 2.0,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.attach_file,
                                  size: 12, color: AppColors.primary),
                              SizedBox(width: 3),
                              Text(
                                'Фото/чек',
                                style: TextStyle(
                                  fontSize: 11.0,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (reading.comment != null && reading.comment!.isNotEmpty) ...[
                  const SizedBox(height: 4.0),
                  Text(
                    reading.comment!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.0,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showActions) ...[
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                size: 20.0,
                color: AppColors.textSecondary,
              ),
              onPressed: onDelete,
              tooltip: 'Видалити',
            ),
            IconButton(
              icon: const Icon(
                Icons.edit_outlined,
                size: 20.0,
                color: AppColors.textSecondary,
              ),
              onPressed: onEdit,
              tooltip: 'Редагувати',
            ),
          ],
        ],
      ),
    );
  }
}
