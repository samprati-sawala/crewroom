import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/chat_message.dart';
import '../../../../domain/models/crew_agent.dart';
import '../../../core/theme.dart';

class TranscriptPanel extends StatefulWidget {
  const TranscriptPanel({
    super.key,
    required this.messages,
    required this.agents,
    required this.onClear,
    this.compact = false,
  });

  final List<ChatMessage> messages;
  final List<CrewAgent> agents;
  final VoidCallback onClear;
  final bool compact;

  @override
  State<TranscriptPanel> createState() => _TranscriptPanelState();
}

class _TranscriptPanelState extends State<TranscriptPanel> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant TranscriptPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.messages.length != oldWidget.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Color _accentFor(String? agentId) {
    if (agentId == null) return CrewTheme.primary;
    final found = widget.agents.where((a) => a.id == agentId).firstOrNull;
    return found != null ? Color(found.accentHex) : CrewTheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CrewTheme.surface,
        borderRadius: BorderRadius.circular(widget.compact ? 16 : 20),
        border: Border.all(color: CrewTheme.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.forum_outlined,
                  size: 16,
                  color: CrewTheme.textMuted,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Room Transcript',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: CrewTheme.textPrimary,
                    ),
                  ),
                ),
                if (widget.messages.isNotEmpty)
                  TextButton.icon(
                    onPressed: widget.onClear,
                    style: TextButton.styleFrom(
                      foregroundColor: CrewTheme.textMuted,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 15),
                    label: const Text('Clear', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: widget.messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Say "Good morning, team" or tap a teammate to start.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: CrewTheme.textMuted,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: widget.messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final msg = widget.messages[index];
                      return _MessageBubble(
                        message: msg,
                        accent: _accentFor(msg.agentId),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.accent,
  });

  final ChatMessage message;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (message.role == MessageRole.system) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: CrewTheme.surfaceElevated.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CrewTheme.border),
        ),
        child: Text(
          message.text,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.4,
            color: CrewTheme.textMuted,
          ),
        ),
      );
    }

    final isUser = message.role == MessageRole.user;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isUser
                ? CrewTheme.primary.withValues(alpha: 0.18)
                : message.isError
                    ? CrewTheme.danger.withValues(alpha: 0.14)
                    : CrewTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isUser
                  ? CrewTheme.primary.withValues(alpha: 0.45)
                  : message.isError
                      ? CrewTheme.danger.withValues(alpha: 0.5)
                      : accent.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isUser ? 'You' : (message.agentName ?? 'Teammate'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isUser
                      ? CrewTheme.primary
                      : message.isError
                          ? CrewTheme.danger
                          : accent,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                message.text,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.42,
                  color: CrewTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
