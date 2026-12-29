import 'package:flutter/foundation.dart';

enum VoiceEngine { device, gemini }

@immutable
class AppSettings {
  const AppSettings({
    this.voiceEngine = VoiceEngine.gemini,
    this.languageCode = 'en-IN',
    this.chatModel = 'gemini-helium',
    this.handsFree = false,
    this.autoSpeak = true,
  });

  final VoiceEngine voiceEngine;
  final String languageCode;
  final String chatModel;
  final bool handsFree;
  final bool autoSpeak;

  static const List<({String code, String label})> supportedLanguages = [
    (code: 'en-IN', label: 'English (India)'),
    (code: 'en-US', label: 'English (US)'),
    (code: 'en-GB', label: 'English (UK)'),
    (code: 'hi-IN', label: 'Hindi'),
    (code: 'es-ES', label: 'Spanish'),
    (code: 'fr-FR', label: 'French'),
  ];

  static const List<({String id, String label})> supportedModels = [
    (id: 'gemini-helium', label: 'Gemini Helium (Fast default)'),
    (id: 'gemini-4-neon', label: 'Gemini 4 Neon (Deeper reasoning)'),
    (id: 'gemini-3.5-flash-lite', label: 'Gemini 3.5 Flash-Lite (Lowest latency)'),
  ];

  static const List<String> availableGeminiVoices = [
    'Kore',
    'Puck',
    'Zephyr',
    'Charon',
    'Leda',
    'Orus',
    'Aoede',
    'Fenrir',
  ];

  AppSettings copyWith({
    VoiceEngine? voiceEngine,
    String? languageCode,
    String? chatModel,
    bool? handsFree,
    bool? autoSpeak,
  }) {
    return AppSettings(
      voiceEngine: voiceEngine ?? this.voiceEngine,
      languageCode: languageCode ?? this.languageCode,
      chatModel: chatModel ?? this.chatModel,
      handsFree: handsFree ?? this.handsFree,
      autoSpeak: autoSpeak ?? this.autoSpeak,
    );
  }

  Map<String, dynamic> toJson() => {
        'voiceEngine': voiceEngine.name,
        'languageCode': languageCode,
        'chatModel': chatModel,
        'handsFree': handsFree,
        'autoSpeak': autoSpeak,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final engineName = json['voiceEngine'] as String?;
    return AppSettings(
      voiceEngine: engineName == VoiceEngine.device.name
          ? VoiceEngine.device
          : VoiceEngine.gemini,
      languageCode: json['languageCode'] as String? ?? 'en-IN',
      chatModel: json['chatModel'] as String? ?? 'gemini-helium',
      handsFree: json['handsFree'] as bool? ?? false,
      autoSpeak: json['autoSpeak'] as bool? ?? true,
    );
  }
}
