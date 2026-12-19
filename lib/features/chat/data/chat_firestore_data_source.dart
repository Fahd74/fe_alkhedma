import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';

abstract interface class ChatMessageReadDataSource {
  Stream<ChatMessageBatch> watchMessages(String bookingId);
}

class FirestoreChatMessageReadDataSource implements ChatMessageReadDataSource {
  FirestoreChatMessageReadDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<ChatMessageBatch> watchMessages(String bookingId) {
    if (bookingId.trim().isEmpty) {
      throw ArgumentError.value(bookingId, 'bookingId', 'Must not be empty.');
    }

    return _firestore
        .collection('bookingChats')
        .doc(bookingId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => ChatMessageBatch(
            messages: snapshot.docs
                .map(
                  (document) => ChatMessage.fromFirestore(
                    documentId: document.id,
                    data: document.data(),
                  ),
                )
                .toList(growable: false),
            isFromCache: snapshot.metadata.isFromCache,
          ),
        );
  }
}
