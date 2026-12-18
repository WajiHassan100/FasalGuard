/// Typed error thrown when a cloud-backed repository operation is attempted
/// without a signed-in Firebase user.
class NotSignedIn implements Exception {
  const NotSignedIn([this.operation = 'firestore_operation']);

  final String operation;

  @override
  String toString() => 'NotSignedIn: authentication required for $operation';
}
