import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/crew_agent.dart';
import '../../../core/theme.dart';
import '../../settings/views/agent_editor_dialog.dart';
import '../../settings/views/settings_sheet.dart';
import '../view_models/room_view_model.dart';
import 'agent_tile.dart';
import 'transcript_panel.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.viewModel});

  final RoomViewModel viewModel;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final TextEditingController _composer = TextEditingController();
  final FocusNode _inputFocus = FocusNode();

  @override
  void dispose() {
    _composer.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _submitText() {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
    _composer.clear();
    widget.viewModel.sendMessage(text);
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SettingsSheet(viewModel: widget.viewModel),
    );
  }

  Future<void> _openAgentEditor([CrewAgent? existing]) async {
    final result = await showDialog<CrewAgent>(
      context: context,
      builder: (_) => AgentEditorDialog(existing: existing),
    );
    if (result != null) {
      await widget.viewModel.addOrUpdateAgent(result);
    }
  }

  Future<void> _showAgentOptions(CrewAgent agent) async {
    if (!agent.isCustom) {
      widget.viewModel.selectAgent(agent.id);
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Edit ${agent.name}'),
              onTap: () => Navigator.of(ctx).pop('edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: CrewTheme.danger),
              title: Text(
                'Remove ${agent.name}',
                style: const TextStyle(color: CrewTheme.danger),
              ),
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (action == 'edit') {
      await _openAgentEditor(agent);
    } else if (action == 'delete') {
      await widget.viewModel.removeCustomAgent(agent.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape):
            widget.viewModel.stopAll,
      },
      child: Focus(
        autofocus: true,
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final vm = widget.viewModel;
            if (!vm.initialized) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            return Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    _TopBar(
                      hasApiKey: vm.hasApiKey,
                      isBusy: vm.isBusy,
                      onStandup: vm.startStandup,
                      onAddAgent: _openAgentEditor,
                      onOpenSettings: _openSettings,
                    ),
                    if (vm.statusBanner != null)
                      _BannerBar(
                        text: vm.statusBanner!,
                        onDismiss: vm.dismissBanner,
                      ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 900;
                          if (wide) {
                            return _WideStage(
                              vm: vm,
                              onAgentLongPress: _showAgentOptions,
                            );
                          }
                          return _CompactStage(
                            vm: vm,
                            onAgentLongPress: _showAgentOptions,
                          );
                        },
                      ),
                    ),
                    _ComposerDock(
                      vm: vm,
                      controller: _composer,
                      focusNode: _inputFocus,
                      onSubmit: _submitText,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.hasApiKey,
    required this.isBusy,
    required this.onStandup,
    required this.onAddAgent,
    required this.onOpenSettings,
  });

  final bool hasApiKey;
  final bool isBusy;
  final VoidCallback onStandup;
  final VoidCallback onAddAgent;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F8CFF), Color(0xFF2DD4BF)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.graphic_eq_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CrewRoom',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: CrewTheme.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  hasApiKey ? 'Gemini live' : 'Demo mode',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: hasApiKey ? CrewTheme.success : const Color(0xFFF5A623),
                  ),
                ),
              ],
            ),
          ),
          if (!compact)
            OutlinedButton.icon(
              onPressed: isBusy ? null : onStandup,
              style: OutlinedButton.styleFrom(
                foregroundColor: CrewTheme.textPrimary,
                side: const BorderSide(color: CrewTheme.border),
              ),
              icon: const Icon(Icons.groups_rounded, size: 17),
              label: const Text('Standup'),
            )
          else
            IconButton(
              tooltip: 'Team Standup',
              onPressed: isBusy ? null : onStandup,
              icon: const Icon(Icons.groups_rounded),
            ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Add custom teammate',
            onPressed: onAddAgent,
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: onOpenSettings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
    );
  }
}

class _BannerBar extends StatelessWidget {
  const _BannerBar({
    required this.text,
    required this.onDismiss,
  });

  final String text;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: CrewTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CrewTheme.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: CrewTheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: CrewTheme.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 16),
          ),
        ],
      ),
    );
  }
}

class _WideStage extends StatelessWidget {
  const _WideStage({
    required this.vm,
    required this.onAgentLongPress,
  });

  final RoomViewModel vm;
  final void Function(CrewAgent) onAgentLongPress;

  @override
  Widget build(BuildContext context) {
    Widget buildTile(CrewAgent agent) => AgentTile(
          agent: agent,
          activity: vm.activityFor(agent.id),
          isSelected: agent.id == vm.activeAgentId,
          onTap: () => vm.selectAgent(agent.id),
          onLongPress: () => onAgentLongPress(agent),
        );

    final stage = vm.agents.length <= 4
        ? Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    if (vm.agents.isNotEmpty)
                      Expanded(child: buildTile(vm.agents[0])),
                    if (vm.agents.length > 1) ...[
                      const SizedBox(width: 14),
                      Expanded(child: buildTile(vm.agents[1])),
                    ],
                  ],
                ),
              ),
              if (vm.agents.length > 2) ...[
                const SizedBox(height: 14),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: buildTile(vm.agents[2])),
                      if (vm.agents.length > 3) ...[
                        const SizedBox(width: 14),
                        Expanded(child: buildTile(vm.agents[3])),
                      ] else
                        const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                ),
              ],
            ],
          )
        : GridView.builder(
            itemCount: vm.agents.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 380,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) => buildTile(vm.agents[index]),
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Expanded(flex: 6, child: stage),
          const SizedBox(width: 14),
          Expanded(
            flex: 4,
            child: TranscriptPanel(
              messages: vm.messages,
              agents: vm.agents,
              onClear: vm.clearTranscript,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactStage extends StatelessWidget {
  const _CompactStage({
    required this.vm,
    required this.onAgentLongPress,
  });

  final RoomViewModel vm;
  final void Function(CrewAgent) onAgentLongPress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: GridView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: vm.agents.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 1,
                mainAxisSpacing: 10,
                childAspectRatio: 1.18,
              ),
              itemBuilder: (context, index) {
                final agent = vm.agents[index];
                return AgentTile(
                  agent: agent,
                  activity: vm.activityFor(agent.id),
                  isSelected: agent.id == vm.activeAgentId,
                  onTap: () => vm.selectAgent(agent.id),
                  onLongPress: () => onAgentLongPress(agent),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TranscriptPanel(
              messages: vm.messages,
              agents: vm.agents,
              onClear: vm.clearTranscript,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposerDock extends StatelessWidget {
  const _ComposerDock({
    required this.vm,
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
  });

  final RoomViewModel vm;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final hint = vm.isListening
        ? (vm.liveTranscript.isNotEmpty
            ? vm.liveTranscript
            : 'Listening…')
        : 'Message ${vm.activeAgent.name}, or start with "team"…';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: const BoxDecoration(
        color: CrewTheme.surface,
        border: Border(top: BorderSide(color: CrewTheme.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            children: [
              _RoundControl(
                tooltip: vm.isListening ? 'Stop listening' : 'Speak',
                color: vm.isListening ? CrewTheme.danger : CrewTheme.primary,
                icon: vm.isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                onPressed: vm.toggleListening,
              ),
              const SizedBox(width: 8),
              if (vm.isBusy || vm.isListening) ...[
                _RoundControl(
                  tooltip: 'Stop (Esc)',
                  color: CrewTheme.surfaceElevated,
                  icon: Icons.stop_rounded,
                  iconColor: CrewTheme.danger,
                  onPressed: vm.stopAll,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSubmit(),
                  decoration: InputDecoration(
                    hintText: hint,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: vm.isBusy ? null : onSubmit,
                style: FilledButton.styleFrom(
                  backgroundColor: CrewTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Icon(Icons.arrow_upward_rounded, size: 19),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.tooltip,
    required this.color,
    required this.icon,
    required this.onPressed,
    this.iconColor = Colors.white,
  });

  final String tooltip;
  final Color color;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: iconColor, size: 22),
          ),
        ),
      ),
    );
  }
}
