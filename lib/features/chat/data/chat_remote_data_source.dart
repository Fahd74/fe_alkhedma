import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';

abstract interface class ChatMessageRemoteDataSource {
  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  });

  Future<ChatMessagePage> fetchMessagesPage({
    required String bookingId,
    int limit = 20,
    String? cursor,
  });
}

class ApiChatMessageRemoteDataSource implements ChatMessageRemoteDataSource {
  const ApiChatMessageRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<ChatMessagePage> fetchMessagesPage({
    required String bookingId,
    int limit = 20,
    String? cursor,
  }) async {
    if (bookingId.trim().isEmpty) {
      throw ArgumentError.value(bookingId, 'bookingId', 'Must not be empty.');
    }
    final boundedLimit = limit.clamp(1, 50);
    final response = await _apiClient.get(
      '/api/v1/bookings/${Uri.encodeComponent(bookingId)}/chat/messages',
      options: RequestOptions(
        queryParameters: {
          'limit': boundedLimit,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
      ),
    );
    if (response is! Map || response['data'] is! List) {
      throw const FormatException('Chat history response is invalid.');
    }
    final rawItems = response['data'] as List<dynamic>;
    final messages = rawItems
        .map(
          (item) => ChatMessage.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(growable: false);
    final pagination = response['pagination'] is Map
        ? Map<String, dynamic>.from(response['pagination'] as Map)
        : const <String, dynamic>{};
    return ChatMessagePage(
      messages: messages,
      nextCursor: pagination['nextCursor'] as String?,
      hasMore: pagination['hasMore'] == true,
    );
  }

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
