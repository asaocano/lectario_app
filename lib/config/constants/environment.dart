import 'package:flutter_dotenv/flutter_dotenv.dart';

class Environment {
  static String lectarioApi = dotenv.env['LECTARIO_API'] ?? '';
}
