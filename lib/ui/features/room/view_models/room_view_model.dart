import 'package:flutter/foundation.dart';

import '../../../../data/repositories/crew_repository.dart';
import '../../../../data/services/gemini_service.dart';
import '../../../../data/services/voice_service.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/chat_message.dart';
import '../../../../domain/models/crew_agent.dart';

class RoomViewModel extends ChangeNotifier {
  RoomViewModel({
    required CrewRepository repository,
    required GeminiService geminiService,
    required VoiceService voiceService,
  })  : _gemini = geminiService,
        _voice = voiceService {
    _repository = repository;
  }

  late final CrewRepository _repository;
  final GeminiService _gemini;
  final VoiceService _voice;

  bool _initialized = false;
  bool get initialized => _initialized;

  List<CrewAgent> _agents = List<CrewAgent>.of(CrewAgent.defaults);
  List<CrewAgent> get agents => List.unmodifiable(_agents);

  String _activeAgentId = CrewAgent.defaults.first.id;
  String get activeAgentId => _activeAgentId;

  CrewAgent get activeAgent =>
      _agents.where((a) => a.id == _activeAgentId).firstOrNull ?? _agents.first;

  final Map<String, AgentActivity> _activities = {};
  AgentActivity activityFor(String agentId) =>
      _activities[agentId] ?? AgentActivity.idle;

  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  String? _apiKey;
  bool get hasApiKey => _apiKey != null && _apiKey!.trim().isNotEmpty;

  bool _isListening = false;
  bool get isListening => _isListening;

  String _liveTranscript = '';
  String get liveTranscript => _liveTranscript;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _statusBanner;
  String? get statusBanner => _statusBanner;

  int _turnToken = 0;
  int _msgSeq = 0;

  String _nextId() => 'm_${++_msgSeq}_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> initialize() async {
    if (_initialized) return;
    _agents = await _repository.loadAgents();
    _settings = await _repository.loadSettings();
    _apiKey = await _repository.loadApiKey();
    if (_agents.isNotEmpty && !_agents.any((a) => a.id == _activeAgentId)) {
      _activeAgentId = _agents.first.id;
    }
    _messages.add(
      ChatMessage(
        id: _nextId(),
        role: MessageRole.system,
        timestamp: DateTime.now(),
        text: hasApiKey
            ? 'Live Gemini voice workspace ready. Tap a teammate to focus, say "team" to address everyone, or start a Standup.'
            : 'Demo mode active — try talking to Mira, Kabir, Nora, and Devon right away. Add your Gemini API key in Settings for live AI & Gemini voices.',
      ),
    );
    _initialized = true;
    notifyListeners();
  }

  void selectAgent(String agentId) {
    if (!_agents.any((a) => a.id == agentId)) return;
    _activeAgentId = agentId;
    notifyListeners();
  }

  void dismissBanner() {
    _statusBanner = null;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await _repository.saveSettings(next);
    notifyListeners();
  }

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return;
    await _repository.saveApiKey(trimmed);
    _apiKey = trimmed;
    _repository.resetConversationMemory();
    _statusBanner = 'Gemini API key saved securely on this device.';
    notifyListeners();
  }

  Future<void> clearApiKey() async {
    await _repository.clearApiKey();
    _apiKey = null;
    _repository.resetConversationMemory();
    _statusBanner = 'API key removed. Switched back to demo mode.';
    notifyListeners();
  }

  Future<void> addOrUpdateAgent(CrewAgent agent) async {
    final idx = _agents.indexWhere((a) => a.id == agent.id);
    if (idx >= 0) {
      _agents = List<CrewAgent>.of(_agents)..[idx] = agent;
    } else {
      _agents = [..._agents, agent];
    }
    await _repository.saveCustomAgents(_agents);
    _activeAgentId = agent.id;
    notifyListeners();
  }

  Future<void> removeCustomAgent(String agentId) async {
    final target = _agents.where((a) => a.id == agentId).firstOrNull;
    if (target == null || !target.isCustom) return;
    _agents = _agents.where((a) => a.id != agentId).toList(growable: false);
    _activities.remove(agentId);
    _repository.resetConversationMemory(agentId);
    if (_activeAgentId == agentId && _agents.isNotEmpty) {
      _activeAgentId = _agents.first.id;
    }
    await _repository.saveCustomAgents(_agents);
    notifyListeners();
  }

  Future<void> toggleListening() async {
    if (_isListening) {
      await _voice.stopListening();
      _isListening = false;
      final pending = _liveTranscript.trim();
      _liveTranscript = '';
      notifyListeners();
      if (pending.isNotEmpty) {
        await sendMessage(pending);
      }
      return;
    }

    await stopAll();
    _liveTranscript = '';
    _statusBanner = null;
    try {
      await _voice.startListening(
        localeId: _settings.languageCode,
        onResult: (text, isFinal) {
          _liveTranscript = text;
          notifyListeners();
          if (isFinal && text.trim().isNotEmpty) {
            _isListening = false;
            final utterance = text.trim();
            _liveTranscript = '';
            notifyListeners();
            sendMessage(utterance);
          }
        },
      );
      _isListening = true;
      notifyListeners();
    } catch (e) {
      _isListening = false;
      _statusBanner = e is StateError ? e.message : 'Microphone unavailable: $e';
      notifyListeners();
    }
  }

  Future<void> startStandup() {
    return sendMessage(
      'Team, quick morning standup: share your top focus, next step, and any blocker in 2 sentences.',
      forceStandup: true,
    );
  }

  Future<void> sendMessage(
    String rawText, {
    bool forceStandup = false,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    await _voice.stopListening();
    await _voice.stopSpeaking();
    _isListening = false;
    _liveTranscript = '';

    final myTurn = ++_turnToken;
    _isBusy = true;
    _statusBanner = null;

    final targets = _repository.resolveTargets(
      text: text,
      agents: _agents,
      activeAgentId: _activeAgentId,
      forceStandup: forceStandup,
    );
    if (targets.length == 1) {
      _activeAgentId = targets.first.id;
    }

    _messages.add(
      ChatMessage(
        id: _nextId(),
        role: MessageRole.user,
        text: text,
        timestamp: DateTime.now(),
      ),
    );
    for (final a in targets) {
      _activities[a.id] = AgentActivity.thinking;
    }
    notifyListeners();

    // Fetch replies concurrently so standup turns feel snappy.
    final replyFutures = targets.map((agent) async {
      try {
        final reply = await _repository.askAgent(
          agent: agent,
          prompt: text,
          settings: _settings,
          apiKey: _apiKey,
        );
        return (agent: agent, reply: reply, error: null as String?);
      } catch (e) {
        return (agent: agent, reply: null as String?, error: e.toString());
      }
    }).toList(growable: false);

    final results = await Future.wait(replyFutures);
    if (myTurn != _turnToken) return;

    for (final result in results) {
      if (myTurn != _turnToken) return;
      final agent = result.agent;
      if (result.error != null) {
        _activities[agent.id] = AgentActivity.idle;
        _messages.add(
          ChatMessage(
            id: _nextId(),
            role: MessageRole.agent,
            agentId: agent.id,
            agentName: agent.name,
            text: result.error!,
            timestamp: DateTime.now(),
            isError: true,
          ),
        );
        notifyListeners();
        continue;
      }

      final replyText = result.reply!;
      _messages.add(
        ChatMessage(
          id: _nextId(),
          role: MessageRole.agent,
          agentId: agent.id,
          agentName: agent.name,
          text: replyText,
          timestamp: DateTime.now(),
        ),
      );
      _activities[agent.id] =
          _settings.autoSpeak ? AgentActivity.speaking : AgentActivity.idle;
      notifyListeners();

      if (_settings.autoSpeak) {
        await _speakAgentReply(agent, replyText);
      }
      _activities[agent.id] = AgentActivity.idle;
      notifyListeners();
    }

    if (myTurn == _turnToken) {
      _isBusy = false;
      notifyListeners();
      if (_settings.handsFree) {
        await toggleListening();
      }
    }
  }

  Future<void> _speakAgentReply(CrewAgent agent, String text) async {
    if (_settings.voiceEngine == VoiceEngine.gemini && hasApiKey) {
      try {
        final wav = await _gemini.synthesizeSpeech(
          apiKey: _apiKey!,
          text: text,
          voiceName: agent.geminiVoice,
          voiceStyle: agent.voiceStyle,
        );
        await _voice.playAudioBytes(wav);
        return;
      } catch (e) {
        _statusBanner =
            'Gemini voice unavailable, using device speech instead.';
        notifyListeners();
      }
    }

    await _voice.speakWithDeviceTts(
      text: text,
      languageCode: _settings.languageCode,
      pitch: agent.ttsPitch,
      rate: agent.ttsRate,
    );
  }

  Future<void> stopAll() async {
    _turnToken++;
    _isBusy = false;
    _isListening = false;
    _liveTranscript = '';
    for (final id in _activities.keys.toList()) {
      _activities[id] = AgentActivity.idle;
    }
    await _voice.stopListening();
    await _voice.stopSpeaking();
    notifyListeners();
  }

  void clearTranscript() {
    _messages.clear();
    _repository.resetConversationMemory();
    notifyListeners();
  }

  @override
  void dispose() {
    _voice.dispose();
    _gemini.dispose();
    super.dispose();
  }
}
