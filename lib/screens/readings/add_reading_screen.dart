import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/create_reading/create_reading_bloc.dart';
import '../../bloc/update_reading/update_reading_bloc.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/cached_media_image.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../models/meter_reading.dart';
import '../../models/utility_type.dart';

/// Екран створення та редагування показника лічильника (Завдання 7, 8 Лаб. №6).
///
/// Керується спеціалізованими BLoC:
/// - [CreateReadingBloc] при створенні нового запису
/// - [UpdateReadingBloc] при редагуванні існуючого запису
class AddReadingScreen extends StatefulWidget {
  final MeterReading? readingToEdit;
  final List<MeterReading> existingReadings;

  const AddReadingScreen({
    super.key,
    this.readingToEdit,
    this.existingReadings = const [],
  });

  @override
  State<AddReadingScreen> createState() => _AddReadingScreenState();
}

class _AddReadingScreenState extends State<AddReadingScreen> {
  final _formKey = GlobalKey<FormState>();
  late UtilityType _selectedType;
  late final TextEditingController _valueController;
  late final TextEditingController _dateController;
  late final TextEditingController _commentController;
  late DateTime _selectedDate;

  Uint8List? _pickedBytes;
  String? _pickedFileName;
  String? _pickedContentType;

  bool get _isEditing => widget.readingToEdit != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.readingToEdit;
    _selectedType = edit?.type ?? UtilityType.water;
    _valueController = TextEditingController(
      text: edit != null ? edit.value.toString() : '257',
    );
    _selectedDate = edit?.date ?? DateTime.now();
    _dateController = TextEditingController(
      text: _formatDate(_selectedDate),
    );
    _commentController = TextEditingController(
      text: edit?.comment ?? '',
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CreateReadingBloc>().add(CreateReadingReset());
      context.read<UpdateReadingBloc>().add(UpdateReadingReset());
      if (Uri.base.queryParameters['validate'] == 'true') {
        _valueController.clear();
        _formKey.currentState?.validate();
      }
    });
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day.$month.$year';
  }

  @override
  void dispose() {
    _valueController.dispose();
    _dateController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _pickAttachment() async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (file != null) {
      final bytes = await file.readAsBytes();
      final ext = (file.extension ?? 'jpg').toLowerCase();
      final mime = ext == 'png'
          ? 'image/png'
          : (ext == 'webp' ? 'image/webp' : 'image/jpeg');
      if (mounted) {
        setState(() {
          _pickedBytes = bytes;
          _pickedFileName = file.name;
          _pickedContentType = mime;
        });
      }
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final val =
        double.tryParse(_valueController.text.trim().replaceAll(',', '.')) ??
            0.0;
    final comment = _commentController.text.trim().isNotEmpty
        ? _commentController.text.trim()
        : null;

    if (_isEditing) {
      context.read<UpdateReadingBloc>().add(
            UpdateReadingSubmitted(
              originalReading: widget.readingToEdit!,
              type: _selectedType,
              value: val,
              date: _selectedDate,
              comment: comment,
              newAttachmentBytes: _pickedBytes,
              newAttachmentFileName: _pickedFileName,
              newAttachmentContentType: _pickedContentType,
            ),
          );
    } else {
      context.read<CreateReadingBloc>().add(
            CreateReadingSubmitted(
              type: _selectedType,
              value: val,
              date: _selectedDate,
              comment: comment,
              existingReadings: widget.existingReadings,
              attachmentBytes: _pickedBytes,
              attachmentFileName: _pickedFileName,
              attachmentContentType: _pickedContentType,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CreateReadingBloc, CreateReadingState>(
          listener: (context, state) {
            if (state is ReadingCreateSuccessState) {
              Navigator.of(context).pop(state.createdReading);
            }
          },
        ),
        BlocListener<UpdateReadingBloc, UpdateReadingState>(
          listener: (context, state) {
            if (state is ReadingUpdateSuccessState) {
              Navigator.of(context).pop(state.updatedReading);
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: Text(
            _isEditing ? 'Редагувати показник' : 'Новий показник',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          elevation: 0,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Банер помилки із CreateReadingBloc / UpdateReadingBloc
                    _buildErrorBanner(),

                    const Text(
                      'Тип послуги',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: AppStyles.radiusLg,
                        border:
                            Border.all(color: AppColors.border, width: 1.2),
                        boxShadow: AppStyles.softShadow,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<UtilityType>(
                          value: _selectedType,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down,
                              color: AppColors.textSecondary),
                          items: UtilityType.values.map((type) {
                            return DropdownMenuItem<UtilityType>(
                              value: type,
                              child: Row(
                                children: [
                                  Icon(type.icon, color: type.color, size: 22),
                                  const SizedBox(width: 12),
                                  Text(
                                    type.displayName,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedType = val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    CustomTextField(
                      label: 'Показник лічильника (${_selectedType.unit})',
                      controller: _valueController,
                      prefixIcon: Icons.speed,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: Validators.meterReading,
                    ),
                    const SizedBox(height: 20),

                    CustomTextField(
                      label: 'Дата показника',
                      controller: _dateController,
                      prefixIcon: Icons.calendar_today_outlined,
                      readOnly: true,
                      onTap: _pickDate,
                    ),
                    const SizedBox(height: 20),

                    CustomTextField(
                      label: 'Коментар (необов\'язково)',
                      controller: _commentController,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),

                    // Секція прикріплення фото лічильника або квитанції (Supabase Storage)
                    _buildAttachmentSection(),
                    const SizedBox(height: 32),

                    // Кнопки дій із індикацією стану BLoC
                    _buildActionButtons(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return BlocBuilder<CreateReadingBloc, CreateReadingState>(
      builder: (context, createState) {
        return BlocBuilder<UpdateReadingBloc, UpdateReadingState>(
          builder: (context, updateState) {
            String? errorMsg;
            if (createState is ReadingCreateErrorState) {
              errorMsg = createState.message;
            } else if (updateState is ReadingUpdateErrorState) {
              errorMsg = updateState.message;
            }
            if (errorMsg == null) return const SizedBox.shrink();

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withAlpha(120)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMsg,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAttachmentSection() {
    final existingUrl = widget.readingToEdit?.attachmentUrl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppStyles.radiusLg,
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: AppStyles.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_upload_outlined,
                  size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Фото лічильника або квитанції (опціонально)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_pickedBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                _pickedBytes!,
                height: 130,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Обрано файл: $_pickedFileName (${(_pickedBytes!.length / 1024).toStringAsFixed(1)} КБ)',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ] else if (existingUrl != null && existingUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedMediaImage(
                imageUrl: existingUrl,
                height: 130,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: _pickAttachment,
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: Text(
              _pickedBytes != null || existingUrl != null
                  ? 'Змінити фото'
                  : 'Вибрати фото з пристрою',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return BlocBuilder<CreateReadingBloc, CreateReadingState>(
      builder: (context, createState) {
        return BlocBuilder<UpdateReadingBloc, UpdateReadingState>(
          builder: (context, updateState) {
            final isLoading = createState is ReadingCreatingState ||
                updateState is ReadingUpdatingState;

            return Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    text: 'Скасувати',
                    onPressed:
                        isLoading ? null : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: PrimaryButton(
                    text: _isEditing ? 'Оновити' : 'Зберегти',
                    isLoading: isLoading,
                    onPressed: isLoading ? null : _save,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
