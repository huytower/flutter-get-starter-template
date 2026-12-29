part of 'firestore_sync_service.dart';

extension _FirestoreUserStream on FirestoreSyncService {
  Stream<List<Map<String, dynamic>>> _watchUser(
    String userId,
    int epoch,
    Stream<QuerySnapshot<Map<String, dynamic>>> source,
  ) => Stream.multi((output) {
    if (_stoppedUsers.contains(userId) || epoch != (_userEpochs[userId] ?? 0)) {
      output.close();
      return;
    }
    final subscription = source.listen(
      (snapshot) {
        if (_stoppedUsers.contains(userId) ||
            epoch != (_userEpochs[userId] ?? 0))
          return;
        output.add(
          snapshot.docs
              .map((document) => {...document.data(), 'remoteId': document.id})
              .toList(),
        );
      },
      onError: output.addError,
      onDone: output.close,
    );
    void stop() {
      unawaited(
        subscription.cancel().catchError((Object _) {
          'Listener cancellation failed during session cleanup'.Log(
            'FirestoreSyncService',
          );
        }),
      );
      output.close();
    }

    (_streamStops[userId] ??= {}).add(stop);
    output.onCancel = () {
      _streamStops[userId]?.remove(stop);
      return subscription.cancel();
    };
  }, isBroadcast: source.isBroadcast);
}
