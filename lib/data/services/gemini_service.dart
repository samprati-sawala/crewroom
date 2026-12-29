import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class GeminiReply {
  const GeminiReply({
    required this.text,
    this.interactionId,
  });

  final String text;
  final String? interactionId;
}

class GeminiException implements Exception {
  const GeminiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Lightweight REST client for the Gemini Interactions API (`v1beta`).
///
/// Uses `gemini-helium` (default) for multi-turn agent responses and
/// `gemini-3.8-flash-lite-tts` for expressive per-agent voice synthesis.
class GeminiService {
  GeminiService({
    http.Client? client,
    this.baseUrl = 'https://generativelanguage.googleapis.com',
    this.ttsModel = 'gemini-3.8-flash-lite-tts',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final String ttsModel;

  Future<GeminiReply> sendTurn({
    required String apiKey,
    required String model,
    required String systemInstruction,
    required String userInput,
    String? previousInteractionId,
  }) async {
    final body = <String, dynamic>{
      'model': model,
      'input': userInput,
      'system_instruction': systemInstruction,
      'store': true,
      if (previousInteractionId != null && previousInteractionId.isNotEmpty)
        'previous_interaction_id': previousInteractionId,
    };

    final json = await _postInteractions(apiKey: apiKey, body: body);
    final text = extractText(json);
    if (text.isEmpty) {
      throw const GeminiException('Gemini returned an empty reply.');
    }
    return GeminiReply(
      text: text,
      interactionId: json['id'] as String?,
    );
  }

  Future<Uint8List> synthesizeSpeech({
    required String apiKey,
    required String text,
    required String voiceName,
    String voiceStyle = 'clear and natural',
  }) async {
    final body = <String, dynamic>{
      'model': ttsModel,
      'store': false,
      'input': [
        {
          'type': 'user_input',
          'content': [
            {
              'type': 'text',
              'text': text,
              'annotations': [
                {
                  'type': 'speech_metadata',
                  'style': voiceStyle,
                },
              ],
            },
          ],
        },
      ],
      'response_format': {
        'type': 'audio',
        'mime_type': 'audio/wav',
      },
      'generation_config': {
        'speech_config': [
          {'voice': voiceName},
        ],
      },
    };

    final json = await _postInteractions(apiKey: apiKey, body: body);
    final b64 = extractAudioBase64(json);
    if (b64 == null || b64.isEmpty) {
      throw const GeminiException('Gemini returned no audio data.');
    }
    final bytes = base64Decode(b64);
    return ensureWavHeader(bytes, sampleRate: 24000);
  }

  Future<Map<String, dynamic>> _postInteractions({
    required String apiKey,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$baseUrl/v1beta/interactions');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'x-goog-api-key': apiKey.trim(),
              'content-type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 45));
    } catch (e) {
      throw GeminiException('Could not reach Gemini API: $e');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        // Fall through to error.
      }
      throw const GeminiException('Unexpected response format from Gemini.');
    }

    String serverMessage = '';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic> && err['message'] is String) {
          serverMessage = err['message'] as String;
        }
      }
    } catch (_) {
      // Ignore non-JSON error body.
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        serverMessage.toLowerCase().contains('api key not valid')) {
      throw GeminiException(
        'Gemini rejected this API key. Check your key in Settings.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode == 429) {
      throw const GeminiException(
        'Gemini rate limit reached. Wait a moment and try again.',
        statusCode: 429,
      );
    }
    throw GeminiException(
      serverMessage.isNotEmpty
          ? 'Gemini error: $serverMessage'
          : 'Gemini request failed (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  /// Extracts trailing text output from a raw Interactions API JSON response.
  static String extractText(Map<String, dynamic> json) {
    final steps = json['steps'];
    if (steps is List) {
      final buffer = <String>[];
      for (final step in steps) {
        if (step is! Map<String, dynamic>) continue;
        if (step['type'] != 'model_output') continue;
        final content = step['content'];
        if (content is! List) continue;
        for (final item in content) {
          if (item is Map<String, dynamic> &&
              item['type'] == 'text' &&
              item['text'] is String) {
            buffer.add(item['text'] as String);
          }
        }
      }
      final joined = buffer.join().trim();
      if (joined.isNotEmpty) return joined;
    }
    final fallback = json['output_text'];
    return fallback is String ? fallback.trim() : '';
  }

  /// Extracts the last base64 audio payload from a raw Interactions API response.
  static String? extractAudioBase64(Map<String, dynamic> json) {
    final steps = json['steps'];
    if (steps is List) {
      String? lastAudio;
      for (final step in steps) {
        if (step is! Map<String, dynamic>) continue;
        if (step['type'] != 'model_output') continue;
        final content = step['content'];
        if (content is! List) continue;
        for (final item in content) {
          if (item is Map<String, dynamic> &&
              item['type'] == 'audio' &&
              item['data'] is String) {
            lastAudio = item['data'] as String;
          }
        }
      }
      if (lastAudio != null) return lastAudio;
    }
    final outputAudio = json['output_audio'];
    if (outputAudio is Map<String, dynamic> && outputAudio['data'] is String) {
      return outputAudio['data'] as String;
    }
    return null;
  }

  /// Wraps raw 16-bit mono PCM bytes with a standard RIFF/WAVE header if missing.
  static Uint8List ensureWavHeader(Uint8List bytes, {int sampleRate = 24000}) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46) {
      return bytes;
    }
    final header = ByteData(44);
    final dataLen = bytes.length;
    header.setUint32(0, 0x52494646, Endian.big); // RIFF
    header.setUint32(4, 36 + dataLen, Endian.little);
    header.setUint32(8, 0x57415645, Endian.big); // WAVE
    header.setUint32(12, 0x666d7420, Endian.big); // fmt 
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // audio format = PCM
    header.setUint16(22, 1, Endian.little); // channels = 1
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    header.setUint16(32, 2, Endian.little); // block align
    header.setUint16(34, 16, Endian.little); // bits per sample
    header.setUint32(36, 0x64617461, Endian.big); // data
    header.setUint32(40, dataLen, Endian.little);

    final out = Uint8List(44 + dataLen);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataLen, bytes);
    return out;
  }

  void dispose() {
    _client.close();
  }
}
