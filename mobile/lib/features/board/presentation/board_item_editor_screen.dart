/**
 * @file board_item_editor_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description editor estrutural de cards e pastas
 * @motivation Entregar criação/edição com nome obrigatório, personalização por idioma e bloqueio anti-ciclo.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../../core/platform/native_audio_recording_service.dart';
import '../../../../core/platform/native_image_media_service.dart';
import '../../../shared/domain/value_objects/language_code.dart';
import '../../i18n/presentation/providers/i18n_providers.dart';
import '../../settings/presentation/providers/settings_providers.dart';
import '../domain/entities/board_item.dart';
import '../domain/entities/board_item_draft.dart';
import '../domain/value_objects/alarm_time.dart';
import 'providers/board_providers.dart';
import 'providers/media_providers.dart';

/// Tela de criação/edição de item estrutural da prancha.
class BoardItemEditorScreen extends ConsumerStatefulWidget {
  /// Cria o editor.
  const BoardItemEditorScreen({this.itemId, super.key});

  /// Item editado. Quando nulo, cria um item novo.
  final int? itemId;

  @override
  ConsumerState<BoardItemEditorScreen> createState() =>
      _BoardItemEditorScreenState();
}

class _BoardItemEditorScreenState extends ConsumerState<BoardItemEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _labelController = TextEditingController();
  final _customPtController = TextEditingController();
  final _customEnController = TextEditingController();
  final _customEsController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _alarmController = TextEditingController();
  final _audioRecorder = NativeAudioRecordingService();

  BoardItemType _type = BoardItemType.card;
  int _parentId = 0;
  bool _composeMode = false;
  bool _initialized = false;
  bool _saving = false;
  bool _isRecordingAudio = false;
  String? _imageReference;
  String? _audioPath;

  bool get _isEditing => widget.itemId != null;

  @override
  void dispose() {
    _labelController.dispose();
    _customPtController.dispose();
    _customEnController.dispose();
    _customEsController.dispose();
    _telephoneController.dispose();
    _alarmController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(boardItemsProvider);
    final strings = ref.watch(appStringsProvider);
    final resolve = ref.watch(resolveItemLabelProvider);
    final language =
        ref.watch(settingsControllerProvider).value?.language ??
        LanguageCode.ptBr;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? strings.editorEditTitle : strings.editorNewTitle,
        ),
      ),
      body: SafeArea(
        child: items.when(
          data: (data) {
            final editingItem = _resolveEditingItem(data);
            _initializeOnce(editingItem);

            if (_isEditing && editingItem == null) {
              return Center(child: Text(strings.editorNotFound));
            }

            final parentOptions = _parentOptions(data, editingItem);

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _labelController,
                    decoration: InputDecoration(
                      labelText: strings.editorName,
                      hintText: strings.editorNameHint,
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.editorNameRequired;
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<BoardItemType>(
                    initialValue: _type,
                    decoration: InputDecoration(labelText: strings.editorType),
                    items: [
                      DropdownMenuItem(
                        value: BoardItemType.card,
                        child: Text(strings.editorTypeCard),
                      ),
                      DropdownMenuItem(
                        value: BoardItemType.folder,
                        child: Text(strings.editorTypeFolder),
                      ),
                      DropdownMenuItem(
                        value: BoardItemType.emergencyPhone,
                        child: Text(strings.editorTypeEmergency),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setState(() {
                        _type = value;
                        if (_type != BoardItemType.folder) {
                          _composeMode = false;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _parentId,
                    decoration: InputDecoration(
                      labelText: strings.editorParent,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 0,
                        child: Text(strings.editorRoot),
                      ),
                      for (final folder in parentOptions)
                        DropdownMenuItem(
                          value: folder.id,
                          child: Text(resolve(folder, language: language)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _parentId = value);
                      }
                    },
                  ),
                  if (_type == BoardItemType.folder) ...[
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _composeMode,
                      onChanged: (value) =>
                          setState(() => _composeMode = value),
                      title: Text(strings.editorCompose),
                      subtitle: Text(strings.editorComposeHelp),
                    ),
                  ],
                  if (_type == BoardItemType.emergencyPhone) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _telephoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: strings.editorTelephone,
                        hintText: strings.editorTelephoneHint,
                        helperText: strings.editorTelephoneHelp,
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                  ],
                  if (_type == BoardItemType.card) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _alarmController,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: strings.editorAlarm,
                        hintText: strings.editorAlarmHint,
                        helperText: strings.editorAlarmHelp,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return null;
                        }

                        if (AlarmTime.tryParse(text) == null) {
                          return strings.editorAlarmInvalid;
                        }

                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    strings.editorCustomLabels,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.editorCustomLabelsHelp,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _customPtController,
                    decoration: InputDecoration(
                      labelText: strings.editorCustomLabelPt,
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _customEnController,
                    decoration: InputDecoration(
                      labelText: strings.editorCustomLabelEn,
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _customEsController,
                    decoration: InputDecoration(
                      labelText: strings.editorCustomLabelEs,
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    strings.editorMedia,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickImageFromGallery,
                        icon: const Icon(Icons.photo_library_rounded),
                        label: Text(strings.editorImage),
                      ),
                      OutlinedButton.icon(
                        onPressed: _captureImageFromCamera,
                        icon: const Icon(Icons.photo_camera_rounded),
                        label: const Text('Câmera'),
                      ),
                      if (_imageReference != null)
                        TextButton(
                          onPressed: () => setState(() => _imageReference = null),
                          child: const Text('Remover imagem'),
                        ),
                    ],
                  ),
                  if (_imageReference != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      strings.editorImageHelp,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _isRecordingAudio
                            ? _stopAudioRecording
                            : _startAudioRecording,
                        icon: Icon(
                          _isRecordingAudio
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                        ),
                        label: Text(
                          _isRecordingAudio
                              ? 'Parar gravação'
                              : strings.editorAudio,
                        ),
                      ),
                      if (_audioPath != null)
                        TextButton(
                          onPressed: () => setState(() => _audioPath = null),
                          child: const Text('Remover áudio'),
                        ),
                    ],
                  ),
                  if (_audioPath != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      strings.editorAudioHelp,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            );
          },
          error: (error, stackTrace) =>
              Center(child: Text(strings.editorLoadError)),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(strings.editorSave),
          ),
        ),
      ),
    );
  }

  BoardItem? _resolveEditingItem(List<BoardItem> items) {
    final itemId = widget.itemId;

    if (itemId == null) {
      return null;
    }

    for (final item in items) {
      if (item.id == itemId) {
        return item;
      }
    }

    return null;
  }

  void _initializeOnce(BoardItem? item) {
    if (_initialized) {
      return;
    }

    _initialized = true;

    if (item == null) {
      return;
    }

    _labelController.text = item.label;
    _customPtController.text = item.customLabels['pt-BR'] ?? '';
    _customEnController.text = item.customLabels['en-US'] ?? '';
    _customEsController.text = item.customLabels['es-ES'] ?? '';
    _imageReference = item.image;
    _audioPath = item.audioPath;
    _telephoneController.text = item.telephone ?? '';
    _alarmController.text = item.alarmTime ?? '';
    _type = item.type;
    _parentId = item.parentId;
    _composeMode = item.composeMode;
  }

  List<BoardItem> _parentOptions(
    List<BoardItem> items,
    BoardItem? editingItem,
  ) {
    final blockedIds = <int>{};

    if (editingItem != null) {
      blockedIds.add(editingItem.id);
      var changed = true;

      while (changed) {
        changed = false;
        for (final item in items) {
          if (blockedIds.contains(item.parentId) && blockedIds.add(item.id)) {
            changed = true;
          }
        }
      }
    }

    return items
        .where((item) => item.isFolder && !blockedIds.contains(item.id))
        .toList()
      ..sort((a, b) => a.label.compareTo(b.label));
  }

  Map<String, String> _buildCustomLabels() {
    return {
      'pt-BR': _customPtController.text,
      'en-US': _customEnController.text,
      'es-ES': _customEsController.text,
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    try {
      final optimizedImage = await ref
          .read(imageMediaServiceProvider)
          .optimizeImageReference(_imageReference);
      final draft = BoardItemDraft(
        parentId: _parentId,
        type: _type,
        label: _labelController.text,
        image: optimizedImage,
        audioPath: _audioPath,
        telephone: _telephoneController.text,
        alarmTime: _alarmController.text,
        composeMode: _composeMode,
        customLabels: _buildCustomLabels(),
      );
      final controller = ref.read(boardCrudControllerProvider);

      if (_isEditing) {
        await controller.update(widget.itemId!, draft);
      } else {
        await controller.create(draft);
      }

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    final service = ref.read(imageMediaServiceProvider);
    if (service is! NativeImageMediaService) {
      return;
    }

    final image = await service.pickFromGallery();
    if (!mounted || image == null) {
      return;
    }

    setState(() => _imageReference = image);
  }

  Future<void> _captureImageFromCamera() async {
    final service = ref.read(imageMediaServiceProvider);
    if (service is! NativeImageMediaService) {
      return;
    }

    final image = await service.captureFromCamera();
    if (!mounted || image == null) {
      return;
    }

    setState(() => _imageReference = image);
  }

  Future<void> _startAudioRecording() async {
    try {
      await _audioRecorder.start();
      if (!mounted) {
        return;
      }
      setState(() => _isRecordingAudio = true);
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _stopAudioRecording() async {
    final path = await _audioRecorder.stop();
    if (!mounted) {
      return;
    }

    setState(() {
      _isRecordingAudio = false;
      _audioPath = path;
    });
  }
}
