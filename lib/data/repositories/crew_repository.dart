import '../../domain/models/app_settings.dart';
import '../../domain/models/crew_agent.dart';
import '../services/gemini_service.dart';
import '../services/storage_service.dart';

/// Coordinates agent routing, per-agent Gemini conversation memory,
/// and zero-config demo mode replies when no API key is configured.
class CrewRepository {
  CrewRepository({
    required GeminiService geminiService,
    required StorageService storageService,
  })  : _gemini = geminiService,
        _storage = storageService;

  final GeminiService _gemini;
  final StorageService _storage;
  final Map<String, String> _interactionIds = {};

  Future<String?> loadApiKey() => _storage.readApiKey();
  Future<void> saveApiKey(String key) => _storage.saveApiKey(key);
  Future<void> clearApiKey() => _storage.clearApiKey();

  Future<AppSettings> loadSettings() => _storage.readSettings();
  Future<void> saveSettings(AppSettings settings) =>
      _storage.saveSettings(settings);

  Future<List<CrewAgent>> loadAgents() async {
    final custom = await _storage.readCustomAgents();
    return [...CrewAgent.defaults, ...custom];
  }

  Future<void> saveCustomAgents(List<CrewAgent> allAgents) {
    final custom = allAgents.where((a) => a.isCustom).toList(growable: false);
    return _storage.saveCustomAgents(custom);
  }

  void resetConversationMemory([String? agentId]) {
    if (agentId == null) {
      _interactionIds.clear();
    } else {
      _interactionIds.remove(agentId);
    }
  }

  /// Detects whether a message addresses the entire team or a specific agent.
  static bool isTeamBroadcast(String text) {
    final lower = text.trim().toLowerCase();
    return RegExp(
      r'^(?:hey\s+|hi\s+|good\s+\w+[,\s]+)?(?:team|everyone|everybody|crew|all)\b',
    ).hasMatch(lower);
  }

  /// Resolves which agent(s) should respond to the utterance.
  List<CrewAgent> resolveTargets({
    required String text,
    required List<CrewAgent> agents,
    required String activeAgentId,
    bool forceStandup = false,
  }) {
    if (agents.isEmpty) return const [];
    if (forceStandup || isTeamBroadcast(text)) {
      return List<CrewAgent>.of(agents);
    }
    for (final agent in agents) {
      if (agent.isAddressedIn(text)) {
        return [agent];
      }
    }
    final active = agents.where((a) => a.id == activeAgentId).firstOrNull;
    return [active ?? agents.first];
  }

  Future<String> askAgent({
    required CrewAgent agent,
    required String prompt,
    required AppSettings settings,
    required String? apiKey,
  }) async {
    if (apiKey == null || apiKey.trim().isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 550));
      return _demoReply(agent, prompt);
    }

    final languageHint = _languageInstruction(settings.languageCode);
    final systemPrompt =
        '${agent.systemPrompt}\n\nPreferred response language context: $languageHint.';

    final reply = await _gemini.sendTurn(
      apiKey: apiKey,
      model: settings.chatModel,
      systemInstruction: systemPrompt,
      userInput: prompt,
      previousInteractionId: _interactionIds[agent.id],
    );
    if (reply.interactionId != null && reply.interactionId!.isNotEmpty) {
      _interactionIds[agent.id] = reply.interactionId!;
    }
    return reply.text;
  }

  String _languageInstruction(String code) {
    for (final item in AppSettings.supportedLanguages) {
      if (item.code == code) return item.label;
    }
    return 'English';
  }

  String _demoReply(CrewAgent agent, String prompt) {
    final lower = prompt.toLowerCase();
    final isStandup = lower.contains('standup') || lower.contains('morning');
    switch (agent.id) {
      case 'mira':
        return isStandup
            ? 'Good morning! On product strategy, our top priority today is locking the core user flow and cutting any non-essential scope. Add your Gemini API key in Settings whenever you want live answers.'
            : 'I\'m Mira in demo mode. For "$prompt", I\'d start by defining the single metric that proves success, then shipping the smallest testable version this week.';
      case 'kabir':
        return isStandup
            ? 'Hey crew! I\'ve got two punchy launch concepts ready and a short 15-second hook drafted. Once you connect a Gemini key in Settings, I can riff on real scripts with you.'
            : 'Love that energy! In demo mode, my creative take is to open with a bold visual hook in the first two seconds and keep the message razor sharp.';
      case 'nora':
        return isStandup
            ? 'Research update: I\'ve grouped the key trade-offs into speed, cost, and reliability so we can decide fast. Drop your Gemini key in Settings to run live deep-dives.'
            : 'Quick research angle in demo mode: I\'d check three comparable products first, map the biggest user friction point, and validate our assumption before building.';
      case 'devon':
        return isStandup
            ? 'Ops check-in: timeline looks clear if we freeze scope by Thursday and test across phone and desktop on Friday. Ready to track real tasks once you add your Gemini key.'
            : 'From an ops standpoint in demo mode, I\'d split that into three concrete owners and deadlines so nothing slips past this week.';
      default:
        return 'Hi, I\'m ${agent.name} (${agent.role}) running in demo mode. Add your Gemini API key in Settings to unlock live multi-turn voice conversations.';
    }
  }
}
