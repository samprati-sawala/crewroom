import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/crew_agent.dart';
import '../../../core/theme.dart';

class AgentEditorDialog extends StatefulWidget {
  const AgentEditorDialog({super.key, this.existing});

  final CrewAgent? existing;

  @override
  State<AgentEditorDialog> createState() => _AgentEditorDialogState();
}

class _AgentEditorDialogState extends State<AgentEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _role;
  late final TextEditingController _prompt;
  late String _voice;
  late int _accentHex;

  static const _palette = [
    0xFFF5A623,
    0xFFFF7A59,
    0xFF2DD4BF,
    0xFF818CF8,
    0xFF34D399,
    0xFFF472B6,
    0xFF38BDF8,
    0xFFFBBF24,
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _role = TextEditingController(text: e?.role ?? '');
    _prompt = TextEditingController(
      text: e?.systemPrompt ??
          'Respond as if speaking on a live voice call: helpful, crisp, and natural in 2-4 sentences.',
    );
    _voice = e?.geminiVoice ?? AppSettings.availableGeminiVoices.first;
    _accentHex = e?.accentHex ?? _palette[4];
  }

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _prompt.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final cleanName = _name.text.trim();
    final id = widget.existing?.id ??
        'custom_${cleanName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}_${DateTime.now().millisecondsSinceEpoch}';
    Navigator.of(context).pop(
      CrewAgent(
        id: id,
        name: cleanName,
        role: _role.text.trim(),
        systemPrompt: _prompt.text.trim(),
        accentHex: _accentHex,
        geminiVoice: _voice,
        voiceStyle: 'natural, clear, and conversational',
        avatarAsset: widget.existing?.avatarAsset,
        isCustom: widget.existing?.isCustom ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Teammate' : 'Add Custom Teammate'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'e.g. Asha',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _role,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    hintText: 'e.g. Code Reviewer',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a role' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _voice,
                  decoration: const InputDecoration(labelText: 'Gemini Voice'),
                  items: AppSettings.availableGeminiVoices
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _voice = v);
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Accent Color',
                  style: TextStyle(fontSize: 12, color: CrewTheme.textMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _palette.map((hex) {
                    final selected = hex == _accentHex;
                    return InkWell(
                      onTap: () => setState(() => _accentHex = hex),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? Colors.white
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _prompt,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Instructions / Persona',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Add instructions'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
