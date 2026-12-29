import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/crew_agent.dart';
import '../../../core/theme.dart';

class AgentTile extends StatelessWidget {
  const AgentTile({
    super.key,
    required this.agent,
    required this.activity,
    required this.isSelected,
    required this.onTap,
    this.onLongPress,
  });

  final CrewAgent agent;
  final AgentActivity activity;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final accent = Color(agent.accentHex);
    final isActive = activity != AgentActivity.idle;
    final borderColor = activity == AgentActivity.speaking
        ? accent
        : isSelected
            ? accent.withValues(alpha: 0.78)
            : CrewTheme.border;

    final statusLabel = switch (activity) {
      AgentActivity.speaking => 'Speaking',
      AgentActivity.thinking => 'Thinking…',
      AgentActivity.idle => isSelected ? 'Active' : 'Ready',
    };

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${agent.name}, ${agent.role}, $statusLabel',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: borderColor,
            width: isActive || isSelected ? 2 : 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.28),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ]
              : const [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Material(
            color: CrewTheme.surface,
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildPortrait(accent),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.45, 1.0],
                        colors: [
                          Color(0x000B0E14),
                          Color(0xDC0B0E14),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _StatusPill(
                      label: statusLabel,
                      color: activity == AgentActivity.speaking
                          ? accent
                          : activity == AgentActivity.thinking
                              ? CrewTheme.primary
                              : isSelected
                                  ? CrewTheme.success
                                  : CrewTheme.textMuted,
                      pulsing: isActive,
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                agent.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: CrewTheme.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (agent.isCustom) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Custom',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          agent.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortrait(Color accent) {
    final asset = agent.avatarAsset;
    if (asset != null && asset.isNotEmpty) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) => _initialsFallback(accent),
      );
    }
    return _initialsFallback(accent);
  }

  Widget _initialsFallback(Color accent) {
    final initials = agent.name.trim().isEmpty
        ? '?'
        : agent.name.trim().substring(0, 1).toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.35),
            CrewTheme.surfaceElevated,
          ],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: 44,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.pulsing,
  });

  final String label;
  final Color color;
  final bool pulsing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xB80D1117),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: pulsing ? 0.85 : 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: CrewTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
