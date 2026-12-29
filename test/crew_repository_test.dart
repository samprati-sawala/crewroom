import 'dart:convert';
import 'dart:typed_data';

import 'package:crewroom/data/repositories/crew_repository.dart';
import 'package:crewroom/data/services/gemini_service.dart';
import 'package:crewroom/data/services/storage_service.dart';
import 'package:crewroom/domain/models/app_settings.dart';
import 'package:crewroom/domain/models/crew_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CrewRepository routing', () {
    late CrewRepository repo;

    setUp(() {
      repo = CrewRepository(
        geminiService: GeminiService(),
        storageService: StorageService(),
      );
    });

    test('routes direct name mention to that agent', () {
      final targets = repo.resolveTargets(
        text: 'Kabir, pitch three campaign hooks.',
        agents: CrewAgent.defaults,
        activeAgentId: 'mira',
      );
      expect(targets.map((a) => a.id), ['kabir']);
    });

    test('routes "team" broadcast to all agents', () {
      final targets = repo.resolveTargets(
        text: 'Good morning team, status check?',
        agents: CrewAgent.defaults,
        activeAgentId: 'mira',
      );
      expect(targets.length, CrewAgent.defaults.length);
    });

    test('falls back to active agent when no name is mentioned', () {
      final targets = repo.resolveTargets(
        text: 'Summarize our next milestone.',
        agents: CrewAgent.defaults,
        activeAgentId: 'nora',
      );
      expect(targets.map((a) => a.id), ['nora']);
    });
  });

  group('GeminiService parsing & WAV header', () {
    test('extracts text and interaction id from Interactions API response',
        () async {
      final mockClient = MockClient((req) async {
        expect(req.url.path, '/v1beta/interactions');
        expect(req.headers['x-goog-api-key'], 'test-key');
        final payload = jsonDecode(req.body) as Map<String, dynamic>;
        expect(payload['model'], 'gemini-helium');
        expect(payload['previous_interaction_id'], 'prev_123');
        return http.Response(
          jsonEncode({
            'id': 'int_456',
            'steps': [
              {
                'type': 'model_output',
                'content': [
                  {'type': 'text', 'text': 'Hello from Gemini!'},
                ],
              },
            ],
          }),
          200,
        );
      });

      final service = GeminiService(client: mockClient);
      final reply = await service.sendTurn(
        apiKey: 'test-key',
        model: 'gemini-helium',
        systemInstruction: 'Be concise.',
        userInput: 'Hi',
        previousInteractionId: 'prev_123',
      );

      expect(reply.text, 'Hello from Gemini!');
      expect(reply.interactionId, 'int_456');
    });

    test('adds RIFF/WAVE header to raw PCM bytes', () {
      final pcm = Uint8List.fromList([1, 2, 3, 4]);
      final wav = GeminiService.ensureWavHeader(pcm, sampleRate: 24000);
      expect(wav.length, 48);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(wav.sublist(44), [1, 2, 3, 4]);
    });

    test('keeps existing WAV bytes untouched', () {
      final alreadyWav = Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 9, 9]);
      final out = GeminiService.ensureWavHeader(alreadyWav);
      expect(out, alreadyWav);
    });
  });

  group('Demo mode reply', () {
    test('returns helpful demo reply when apiKey is null', () async {
      final repo = CrewRepository(
        geminiService: GeminiService(),
        storageService: StorageService(),
      );
      final reply = await repo.askAgent(
        agent: CrewAgent.defaults.first,
        prompt: 'Morning standup',
        settings: const AppSettings(),
        apiKey: null,
      );
      expect(reply.toLowerCase(), contains('gemini'));
    });
  });
}
