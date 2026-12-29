import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/app_settings.dart';
import '../../../core/theme.dart';
import '../../room/view_models/room_view_model.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.viewModel});

  final RoomViewModel viewModel;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  final TextEditingController _keyController = TextEditingController();
  bool _obscureKey = true;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final s = vm.settings;

        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: CrewTheme.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'CrewRoom Settings',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: CrewTheme.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Gemini API Key (Stored Locally)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CrewTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  vm.hasApiKey
                      ? 'Key saved securely on this device. Leave blank to keep it.'
                      : 'No key set — CrewRoom runs in demo mode until you add your own key from Google AI Studio.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CrewTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _keyController,
                        obscureText: _obscureKey,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          hintText: vm.hasApiKey
                              ? '••••••••••••••••'
                              : 'Paste Gemini API key',
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        final raw = _keyController.text.trim();
                        if (raw.isEmpty) return;
                        await vm.saveApiKey(raw);
                        _keyController.clear();
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
                if (vm.hasApiKey) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: vm.clearApiKey,
                      style: TextButton.styleFrom(
                        foregroundColor: CrewTheme.danger,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Clear saved key'),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: s.chatModel,
                  decoration: const InputDecoration(
                    labelText: 'Chat Model',
                  ),
                  items: AppSettings.supportedModels
                      .map(
                        (m) => DropdownMenuItem(
                          value: m.id,
                          child: Text(m.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      vm.updateSettings(s.copyWith(chatModel: value));
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: s.languageCode,
                  decoration: const InputDecoration(
                    labelText: 'Voice & Language',
                  ),
                  items: AppSettings.supportedLanguages
                      .map(
                        (l) => DropdownMenuItem(
                          value: l.code,
                          child: Text(l.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      vm.updateSettings(s.copyWith(languageCode: value));
                    }
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Voice Synthesis Engine',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CrewTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<VoiceEngine>(
                  segments: const [
                    ButtonSegment(
                      value: VoiceEngine.gemini,
                      icon: Icon(Icons.graphic_eq, size: 17),
                      label: Text('Gemini TTS'),
                    ),
                    ButtonSegment(
                      value: VoiceEngine.device,
                      icon: Icon(Icons.record_voice_over, size: 17),
                      label: Text('Device Speech'),
                    ),
                  ],
                  selected: {s.voiceEngine},
                  onSelectionChanged: (sel) {
                    vm.updateSettings(s.copyWith(voiceEngine: sel.first));
                  },
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Speak replies aloud'),
                  subtitle: const Text(
                    'Automatically play audio after each teammate answers.',
                    style: TextStyle(fontSize: 12, color: CrewTheme.textMuted),
                  ),
                  value: s.autoSpeak,
                  onChanged: (v) =>
                      vm.updateSettings(s.copyWith(autoSpeak: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hands-free follow-up'),
                  subtitle: const Text(
                    'Reopen the microphone automatically after replies finish.',
                    style: TextStyle(fontSize: 12, color: CrewTheme.textMuted),
                  ),
                  value: s.handsFree,
                  onChanged: (v) =>
                      vm.updateSettings(s.copyWith(handsFree: v)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
