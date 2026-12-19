import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/chat_message.dart';

abstract interface class ChatMessageRemoteDataSource {
  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  });
}

class ApiChatMessageRemoteDataSource implements ChatMessageRemoteDataSource {
  const ApiChatMessageRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  }) async {
    if (bookingId.trim().isEmpty) {
      throw ArgumentError.value(bookingId, 'bookingId', 'Must not be empty.');
    }
    if (text.isEmpty || text.length > ChatMessage.maxLength) {
      throw ArgumentError.value(text, 'text', 'Invalid chat message length.');
    }

    final response = await _apiClient.post(
      '/api/v1/bookings/${Uri.encodeComponent(bookingId)}/chat/messages',
      body: {'text': text},
      options: RequestOptions(idempotencyKey: idempotencyKey),
    );
    if (response is! Map || response['data'] is! Map) {
      throw const FormatException('Chat send response is invalid.');
    }
    return ChatMessage.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }
}
