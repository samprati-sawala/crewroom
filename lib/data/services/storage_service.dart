import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/models/crew_agent.dart';

/// Persists settings & custom agents locally and keeps the Gemini API key in
/// platform secure storage (Keychain / Keystore / Credential Manager / Web Crypto).
class StorageService {
  StorageService({
    FlutterSecureStorage? secureStorage,
  }) : _secure = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  static const _kApiKey = 'crewroom_gemini_api_key';
  static const _kSettings = 'crewroom_settings_v1';
  static const _kCustomAgents = 'crewroom_custom_agents_v1';

  Future<String?> readApiKey() async {
    try {
      final value = await _secure.read(key: _kApiKey);
      return (value != null && value.trim().isNotEmpty) ? value.trim() : null;
    } catch (e) {
      debugPrint('Secure storage read fallback: $e');
      final prefs = await SharedPreferences.getInstance();
      final fallback = prefs.getString(_kApiKey);
      return (fallback != null && fallback.trim().isNotEmpty)
          ? fallback.trim()
          : null;
    }
  }

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    try {
      await _secure.write(key: _kApiKey, value: trimmed);
    } catch (e) {
      debugPrint('Secure storage write fallback: $e');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kApiKey, trimmed);
    }
  }

  Future<void> clearApiKey() async {
    try {
      await _secure.delete(key: _kApiKey);
    } catch (e) {
      debugPrint('Secure storage delete fallback: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kApiKey);
  }

  Future<AppSettings> readSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return AppSettings.fromJson(map);
      }
    } catch (_) {
      // Return defaults on malformed stored JSON.
    }
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  Future<List<CrewAgent>> readCustomAgents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCustomAgents);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(CrewAgent.fromJson)
            .toList(growable: false);
      }
    } catch (_) {
      // Ignore corrupt custom agent cache.
    }
    return const [];
  }

  Future<void> saveCustomAgents(List<CrewAgent> agents) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCustomAgents,
      jsonEncode(agents.map((a) => a.toJson()).toList(growable: false)),
    );
  }
}
