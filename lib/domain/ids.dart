import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();

/// New random id (UUID v4) for anything saved: unique across devices,
/// so records made offline can be synced to a server later without clashes.
String newId() => _uuid.v4();
