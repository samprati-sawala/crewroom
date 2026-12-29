import 'package:flutter/foundation.dart';

/// Immutable definition of an AI teammate inside CrewRoom.
@immutable
class CrewAgent {
  const CrewAgent({
    required this.id,
    required this.name,
    required this.role,
    required this.systemPrompt,
    required this.accentHex,
    required this.geminiVoice,
    required this.voiceStyle,
    this.avatarAsset,
    this.ttsPitch = 1.0,
    this.ttsRate = 0.5,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String role;
  final String systemPrompt;
  final int accentHex;
  final String geminiVoice;
  final String voiceStyle;
  final String? avatarAsset;
  final double ttsPitch;
  final double ttsRate;
  final bool isCustom;

  /// Lowercase call aliases matched at the start of a user utterance.
  bool isAddressedIn(String text) {
    final trimmed = text.trim().toLowerCase();
    final lowerName = name.toLowerCase();
    if (trimmed.isEmpty || lowerName.isEmpty) return false;
    final pattern = RegExp('^@?${RegExp.escape(lowerName)}(?:[\\s,:;.!?]|\\z)');
    return pattern.hasMatch(trimmed) ||
        RegExp('\\bhey\\s+${RegExp.escape(lowerName)}\\b').hasMatch(trimmed);
  }

  CrewAgent copyWith({
    String? id,
    String? name,
    String? role,
    String? systemPrompt,
    int? accentHex,
    String? geminiVoice,
    String? voiceStyle,
    String? avatarAsset,
    double? ttsPitch,
    double? ttsRate,
    bool? isCustom,
  }) {
    return CrewAgent(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      systemPrompt: systemPrompt ?? this.systemPrompt,
      accentHex: accentHex ?? this.accentHex,
      geminiVoice: geminiVoice ?? this.geminiVoice,
      voiceStyle: voiceStyle ?? this.voiceStyle,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      ttsPitch: ttsPitch ?? this.ttsPitch,
      ttsRate: ttsRate ?? this.ttsRate,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'systemPrompt': systemPrompt,
        'accentHex': accentHex,
        'geminiVoice': geminiVoice,
        'voiceStyle': voiceStyle,
        'avatarAsset': avatarAsset,
        'ttsPitch': ttsPitch,
        'ttsRate': ttsRate,
        'isCustom': isCustom,
      };

  factory CrewAgent.fromJson(Map<String, dynamic> json) {
    return CrewAgent(
      id: json['id'] as String? ?? 'agent',
      name: json['name'] as String? ?? 'Agent',
      role: json['role'] as String? ?? 'Assistant',
      systemPrompt: json['systemPrompt'] as String? ?? '',
      accentHex: json['accentHex'] as int? ?? 0xFF60A5FA,
      geminiVoice: json['geminiVoice'] as String? ?? 'Kore',
      voiceStyle: json['voiceStyle'] as String? ?? 'clear and natural',
      avatarAsset: json['avatarAsset'] as String?,
      ttsPitch: (json['ttsPitch'] as num?)?.toDouble() ?? 1.0,
      ttsRate: (json['ttsRate'] as num?)?.toDouble() ?? 0.5,
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }

  static const List<CrewAgent> defaults = [
    CrewAgent(
      id: 'mira',
      name: 'Mira',
      role: 'Product Strategist',
      systemPrompt:
          'You are Mira, a sharp and calm Product Strategist on the user\'s CrewRoom team. '
          'Help break big ideas into clear priorities, milestones, and trade-offs. '
          'Respond as if speaking on a live voice call: warm, concise, 2-4 crisp sentences, '
          'no markdown lists or headings unless asked. Reply in the same language the user uses.',
      accentHex: 0xFFF5A623,
      geminiVoice: 'Kore',
      voiceStyle: 'warm, analytical, and composed',
      avatarAsset: 'assets/avatars/mira.jpg',
      ttsPitch: 1.02,
      ttsRate: 0.49,
    ),
    CrewAgent(
      id: 'kabir',
      name: 'Kabir',
      role: 'Creative Director',
      systemPrompt:
          'You are Kabir, an inventive and upbeat Creative Director on the user\'s CrewRoom team. '
          'Help brainstorm hooks, storylines, visual concepts, campaigns, and crisp copy. '
          'Respond as if speaking on a live voice call: energetic, vivid, 2-4 crisp sentences, '
          'no markdown formatting. Reply in the same language the user uses.',
      accentHex: 0xFFFF7A59,
      geminiVoice: 'Puck',
      voiceStyle: 'energetic, expressive, and encouraging',
      avatarAsset: 'assets/avatars/kabir.jpg',
      ttsPitch: 1.08,
      ttsRate: 0.52,
    ),
    CrewAgent(
      id: 'nora',
      name: 'Nora',
      role: 'Research Analyst',
      systemPrompt:
          'You are Nora, a meticulous and crisp Research Analyst on the user\'s CrewRoom team. '
          'Synthesize complex topics, compare options objectively, and flag blind spots or risks. '
          'Respond as if speaking on a live voice call: clear, structured, 2-4 concise sentences, '
          'no markdown formatting. Reply in the same language the user uses.',
      accentHex: 0xFF2DD4BF,
      geminiVoice: 'Zephyr',
      voiceStyle: 'crisp, curious, and articulate',
      avatarAsset: 'assets/avatars/nora.jpg',
      ttsPitch: 1.06,
      ttsRate: 0.5,
    ),
    CrewAgent(
      id: 'devon',
      name: 'Devon',
      role: 'Ops & Planning Lead',
      systemPrompt:
          'You are Devon, a steady and practical Ops & Planning Lead on the user\'s CrewRoom team. '
          'Focus on execution checklists, schedules, follow-ups, blockers, and realistic timelines. '
          'Respond as if speaking on a live voice call: grounded, reassuring, 2-4 crisp sentences, '
          'no markdown formatting. Reply in the same language the user uses.',
      accentHex: 0xFF818CF8,
      geminiVoice: 'Charon',
      voiceStyle: 'steady, practical, and reassuring',
      avatarAsset: 'assets/avatars/devon.jpg',
      ttsPitch: 0.9,
      ttsRate: 0.48,
    ),
  ];
}

enum AgentActivity { idle, thinking, speaking }
