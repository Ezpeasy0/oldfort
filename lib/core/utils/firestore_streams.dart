import 'package:cloud_firestore/cloud_firestore.dart';

extension ServerReadyQuery<T> on Query<T> {

  Stream<QuerySnapshot<T>> serverReadySnapshots() => snapshots(includeMetadataChanges: true)
      .where((snap) => !(snap.metadata.isFromCache && snap.docs.isEmpty));
}
