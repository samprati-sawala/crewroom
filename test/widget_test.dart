import 'dart:typed_data';

import 'package:crewroom/data/repositories/crew_repository.dart';
import 'package:crewroom/data/services/gemini_service.dart';
import 'package:crewroom/data/services/storage_service.dart';
import 'package:crewroom/data/services/voice_service.dart';
import 'package:crewroom/domain/models/app_settings.dart';
import 'package:crewroom/domain/models/crew_agent.dart';
import 'package:crewroom/main.dart';
import 'package:crewroom/ui/features/room/view_models/room_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryStorage implements StorageService {
  String? _apiKey;
  AppSettings _settings = const AppSettings();
  List<CrewAgent> _customAgents = const [];

  @override
  Future<void> clearApiKey() async => _apiKey = null;

  @override
  Future<String?> readApiKey() async => _apiKey;

  @override
  Future<List<CrewAgent>> readCustomAgents() async => _customAgents;

  @override
  Future<AppSettings> readSettings() async => _settings;

  @override
  Future<void> saveApiKey(String key) async => _apiKey = key;

  @override
  Future<void> saveCustomAgents(List<CrewAgent> agents) async =>
      _customAgents = List.of(agents);

  @override
  Future<void> saveSettings(AppSettings settings) async => _settings = settings;
}

class _NoopVoice implements VoiceService {
  @override
  Future<void> dispose() async {}

  @override
  Future<bool> ensureSpeechReady() async => false;

  @override
  bool get isListening => false;

  @override
  Future<void> playAudioBytes(Uint8List wavBytes) async {}

  @override
  Future<void> speakWithDeviceTts({
    required String text,
    required String languageCode,
    double pitch = 1.0,
    double rate = 0.5,
  }) async {}

  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  }) async {}

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> stopSpeaking() async {}

  @override
  bool get sttAvailable => false;
}

void main() {
  RoomViewModel buildVm() {
    final gemini = GeminiService();
    final storage = _InMemoryStorage();
    final voice = _NoopVoice();
    final repo = CrewRepository(
      geminiService: gemini,
      storageService: storage,
    );
    return RoomViewModel(
      repository: repo,
      geminiService: gemini,
      voiceService: voice,
    );
  }

  testWidgets('CrewRoom renders four default teammates on desktop layout',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final vm = buildVm();
    await tester.pumpWidget(CrewRoomApp(viewModel: vm));
    await tester.pumpAndSettle();

    expect(find.text('CrewRoom'), findsOneWidget);
    expect(find.text('Mira'), findsOneWidget);
    expect(find.text('Kabir'), findsOneWidget);
    expect(find.text('Nora'), findsOneWidget);
    expect(find.text('Devon'), findsOneWidget);
    expect(find.text('Standup'), findsOneWidget);
    expect(find.text('Room Transcript'), findsOneWidget);

    vm.dispose();
  });

  testWidgets('CrewRoom renders cleanly on compact phone layout',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final vm = buildVm();
    await tester.pumpWidget(CrewRoomApp(viewModel: vm));
    await tester.pumpAndSettle();

    expect(find.text('CrewRoom'), findsOneWidget);
    expect(find.text('Room Transcript'), findsOneWidget);

    vm.dispose();
  });
}
