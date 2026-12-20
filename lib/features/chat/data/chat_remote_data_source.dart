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
        .map((item) => ChatMessage.fromJson(_stringKeyedMap(item)))
        .toList(growable: false);
    final pagination = _stringKeyedMap(response['pagination']);
    final hasMore = pagination['hasMore'];
    final nextCursor = pagination['nextCursor'];
    if (hasMore is! bool ||
        (nextCursor != null && (nextCursor is! String || nextCursor.isEmpty)) ||
        (hasMore && nextCursor == null)) {
      // hasMore without a usable cursor would make pagination loop or
      // stall; surface it as a malformed page instead.
      throw const FormatException('Chat history pagination is invalid.');
    }
    return ChatMessagePage(
      messages: messages,
      nextCursor: hasMore ? nextCursor as String : null,
      hasMore: hasMore,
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
    return ChatMessage.fromJson(_stringKeyedMap(response['data']));
  }
}

/// Converts a decoded JSON object to a string-keyed map, rejecting any
/// other shape with a [FormatException] instead of a cast [TypeError].
Map<String, dynamic> _stringKeyedMap(Object? value) {
  if (value is! Map) {
    throw const FormatException('Chat response payload is invalid.');
  }
  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    final key = entry.key;
    if (key is! String) {
      throw const FormatException('Chat response payload is invalid.');
    }
    result[key] = entry.value;
  }
  return result;
}
