import 'package:uuid/uuid.dart';

typedef IdGenerator = String Function();
typedef Clock = DateTime Function();

const _uuid = Uuid();

String uuidV4() => _uuid.v4();

DateTime utcNow() => DateTime.now().toUtc();
