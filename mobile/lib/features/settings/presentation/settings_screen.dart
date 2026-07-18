/**
 * @file settings_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela de preferências de acessibilidade, voz e idioma da prancha
 * @motivation Permitir configurar grade, proteção anti-toque, voz e idioma, persistindo as escolhas do cuidador.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../board/presentation/providers/speech_providers.dart';
import '../../i18n/domain/entities/app_strings.dart';
import '../../i18n/presentation/providers/i18n_providers.dart';
import '../../../shared/domain/value_objects/language_code.dart';
import '../domain/entities/app_settings.dart';
import '../domain/entities/board_grid_size.dart';
import 'providers/settings_providers.dart';

/// Tela de configurações do aplicativo.
class SettingsScreen extends ConsumerWidget {
  /// Cria a tela de configurações.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final strings = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(strings.settingsTitle)),
      body: SafeArea(
        child: settings.when(
          data: (data) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                strings.settingsLanguage,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final language in LanguageCode.values)
                _LanguageOption(
                  label: strings.languageLabel(language.value),
                  selected: data.language == language,
                  onTap: () => controller.setLanguage(language),
                ),
              const Divider(height: 32),
              Text(
                strings.settingsGridSize,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final size in BoardGridSize.values)
                _GridSizeOption(
                  label: _gridSizeLabel(strings, size),
                  selected: data.gridSize == size,
                  onTap: () => controller.setGridSize(size),
                ),
              const Divider(height: 32),
              SwitchListTile(
                value: data.debounceEnabled,
                onChanged: controller.setDebounceEnabled,
                title: Text(strings.settingsDebounce),
                subtitle: Text(strings.settingsDebounceHelp),
              ),
              const Divider(height: 32),
              _VoiceSection(
                settings: data,
                controller: controller,
                strings: strings,
              ),
              const Divider(height: 32),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.backup_rounded),
                title: Text(strings.settingsBackupTitle),
                subtitle: Text(strings.settingsBackupSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(TalkToYouRoutes.backup),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.school_rounded),
                title: const Text('Aprender'),
                subtitle: const Text(
                  'Ativar módulo, escolher pasta e jogar desafios.',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(TalkToYouRoutes.learning),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.picture_as_pdf_rounded),
                title: Text(strings.settingsPrintExportTitle),
                subtitle: Text(strings.settingsPrintExportSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(TalkToYouRoutes.printExport),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.help_outline_rounded),
                title: Text(strings.settingsHelpTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(TalkToYouRoutes.help),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(strings.settingsPrivacyTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(TalkToYouRoutes.privacy),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.volunteer_activism_rounded),
                title: Text(strings.settingsDonationTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(TalkToYouRoutes.donation),
              ),
            ],
          ),
          error: (error, stackTrace) =>
              Center(child: Text(strings.settingsLoadError)),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  String _gridSizeLabel(AppStrings strings, BoardGridSize size) {
    return switch (size) {
      BoardGridSize.auto => strings.gridAuto,
      BoardGridSize.two => strings.gridTwo,
      BoardGridSize.three => strings.gridThree,
      BoardGridSize.four => strings.gridFour,
      BoardGridSize.five => strings.gridFive,
    };
  }
}

/// Opção de idioma acessível.
class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: ListTile(
        onTap: onTap,
        title: Text(label),
        trailing: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected ? colorScheme.primary : colorScheme.outline,
        ),
      ),
    );
  }
}

/// Opção de tamanho de grade acessível, sem depender de widgets de rádio.
class _GridSizeOption extends StatelessWidget {
  const _GridSizeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: ListTile(
        onTap: onTap,
        title: Text(label),
        trailing: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected ? colorScheme.primary : colorScheme.outline,
        ),
      ),
    );
  }
}

/// Seção de configuração de voz (nome, velocidade, tom e teste).
class _VoiceSection extends ConsumerStatefulWidget {
  const _VoiceSection({
    required this.settings,
    required this.controller,
    required this.strings,
  });

  final AppSettings settings;
  final SettingsController controller;
  final AppStrings strings;

  @override
  ConsumerState<_VoiceSection> createState() => _VoiceSectionState();
}

class _VoiceSectionState extends ConsumerState<_VoiceSection> {
  late final TextEditingController _voiceController;
  late double _rate;
  late double _pitch;

  @override
  void initState() {
    super.initState();
    _voiceController = TextEditingController(
      text: widget.settings.voiceName ?? '',
    );
    _rate = widget.settings.speechRate;
    _pitch = widget.settings.speechPitch;
  }

  @override
  void dispose() {
    _voiceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.settingsVoice,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _voiceController,
          decoration: InputDecoration(
            labelText: strings.settingsVoiceName,
            hintText: strings.settingsVoiceNameHint,
            helperText: strings.settingsVoiceNameHelp,
          ),
          onSubmitted: widget.controller.setVoiceName,
        ),
        const SizedBox(height: 16),
        Text('${strings.settingsSpeechRate}: ${_rate.toStringAsFixed(1)}x'),
        Slider(
          value: _rate,
          min: 0.5,
          max: 2,
          divisions: 15,
          label: '${_rate.toStringAsFixed(1)}x',
          onChanged: (value) => setState(() => _rate = value),
          onChangeEnd: widget.controller.setSpeechRate,
        ),
        Text('${strings.settingsSpeechPitch}: ${_pitch.toStringAsFixed(1)}'),
        Slider(
          value: _pitch,
          min: 0.5,
          max: 2,
          divisions: 15,
          label: _pitch.toStringAsFixed(1),
          onChanged: (value) => setState(() => _pitch = value),
          onChangeEnd: widget.controller.setSpeechPitch,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _testVoice,
            icon: const Icon(Icons.volume_up_rounded),
            label: Text(strings.settingsTestVoice),
          ),
        ),
      ],
    );
  }

  Future<void> _testVoice() async {
    final strings = widget.strings;

    await widget.controller.setVoiceName(_voiceController.text);

    await ref
        .read(speechServiceProvider)
        .speak(
          strings.settingsTestVoicePhrase,
          languageCode: widget.settings.language.value,
          voiceName: _voiceController.text.trim().isEmpty
              ? null
              : _voiceController.text.trim(),
          rate: _rate,
          pitch: _pitch,
        );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(strings.settingsTestingVoice)));
  }
}
