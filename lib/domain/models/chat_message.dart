import 'package:flutter/foundation.dart';

enum MessageRole { user, agent, system }

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.agentId,
    this.agentName,
    this.isError = false,
  });

  final String id;
  final MessageRole role;
  final String text;
  final DateTime timestamp;
  final String? agentId;
  final String? agentName;
  final bool isError;

  ChatMessage copyWith({
    String? text,
    bool? isError,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      timestamp: timestamp,
      agentId: agentId,
      agentName: agentName,
      isError: isError ?? this.isError,
    );
  }
}
