import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/encrypted_storage_service.dart';
import 'data/chat_draft_persistence.dart';
import 'data/chat_firestore_data_source.dart';
import 'data/chat_remote_data_source.dart';
import 'data/chat_repository_impl.dart';
import 'domain/chat_repository.dart';

class ChatRepositoryFactory {
  ChatRepositoryFactory({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;
  Future<EncryptedStorageService>? _storageFuture;

  Future<ChatRepository> create() async {
    final storage = await (_storageFuture ??= EncryptedStorageService.open());
    return ChatRepositoryImpl(
      reader: FirestoreChatMessageReadDataSource(FirebaseFirestore.instance),
      sender: ApiChatMessageRemoteDataSource(_apiClient),
      drafts: EncryptedChatDraftPersistence(storage),
    );
  }
}
