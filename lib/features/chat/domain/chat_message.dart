import 'package:cloud_firestore/cloud_firestore.dart';

enum ChatSenderRole {
  customer('customer'),
  provider('provider');

  const ChatSenderRole(this.wireValue);

  final String wireValue;

  static ChatSenderRole parse(Object? value) {
    return switch (value) {
      'customer' => ChatSenderRole.customer,
      'provider' => ChatSenderRole.provider,
      _ => throw FormatException('Unsupported chat sender role: $value'),
    };
  }
}

class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.senderRole,
    required this.text,
    required this.createdAt,
  });

  static const maxLength = 1000;

  final String messageId;
  final ChatSenderRole senderRole;
  final String text;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final messageId = json['messageId'];
    final text = json['text'];
    final createdAt = json['createdAt'];
    if (messageId is! String ||
        messageId.isEmpty ||
        text is! String ||
        text.isEmpty ||
        text.length > maxLength ||
        createdAt is! String) {
      throw const FormatException('Chat message payload is invalid.');
    }

    final parsedAt = DateTime.tryParse(createdAt);
    if (parsedAt == null) {
      throw const FormatException('Chat message timestamp is invalid.');
    }

    return ChatMessage(
      messageId: messageId,
      senderRole: ChatSenderRole.parse(json['senderRole']),
      text: text,
      createdAt: parsedAt.toUtc(),
    );
  }

  factory ChatMessage.fromFirestore({
    required String documentId,
    required Map<String, dynamic> data,
  }) {
    final message = ChatMessage.fromJson({
      ...data,
      'messageId': data['messageId'] ?? documentId,
      'createdAt': switch (data['createdAt']) {
        Timestamp value => value.toDate().toUtc().toIso8601String(),
        DateTime value => value.toUtc().toIso8601String(),
        String value => value,
        _ => null,
      },
    });
    if (message.messageId != documentId) {
      throw const FormatException(
        'Chat message ID does not match its document.',
      );
    }
    return message;
  }
}
