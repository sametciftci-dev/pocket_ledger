import 'package:uuid/uuid.dart';

/// Makes record ids on the device. Injectable so tests get predictable ids.
abstract interface class IdGenerator {
  /// A new random id (UUID v4).
  String newId();

  /// The same id for the same [name], every time and on every device
  /// (UUID v5). Used where two devices must agree on a record's id.
  String idFor(String name);
}

class UuidGenerator implements IdGenerator {
  const UuidGenerator();

  static const _uuid = Uuid();

  /// Namespace for [idFor], fixed for this app.
  static const namespace = '4f8c2a7e-3d1b-5e6f-9a0b-1c2d3e4f5a6b';

  @override
  String newId() => _uuid.v4();

  @override
  String idFor(String name) => _uuid.v5(namespace, name);
}
