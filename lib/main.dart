import 'package:material_ui/material_ui.dart';

import 'data/repositories/crew_repository.dart';
import 'data/services/gemini_service.dart';
import 'data/services/storage_service.dart';
import 'data/services/voice_service.dart';
import 'ui/core/theme.dart';
import 'ui/features/room/view_models/room_view_model.dart';
import 'ui/features/room/views/room_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CrewRoomApp());
}

class CrewRoomApp extends StatefulWidget {
  const CrewRoomApp({super.key, this.viewModel});

  final RoomViewModel? viewModel;

  @override
  State<CrewRoomApp> createState() => _CrewRoomAppState();
}

class _CrewRoomAppState extends State<CrewRoomApp> {
  late final RoomViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      final gemini = GeminiService();
      final storage = StorageService();
      final voice = VoiceService();
      final repo = CrewRepository(
        geminiService: gemini,
        storageService: storage,
      );
      _viewModel = RoomViewModel(
        repository: repo,
        geminiService: gemini,
        voiceService: voice,
      );
      _ownsViewModel = true;
    }
    _viewModel.initialize();
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CrewRoom',
      debugShowCheckedModeBanner: false,
      theme: CrewTheme.dark(),
      home: RoomScreen(viewModel: _viewModel),
    );
  }
}
