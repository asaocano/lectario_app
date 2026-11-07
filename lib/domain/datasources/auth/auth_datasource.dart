import 'package:lectario_app/domain/entities/register_form.dart';

abstract class AuthDatasource {
  Future<void> register(RegisterForm registerForm);
  Future<({bool isAvailable, String? suggestedSlug})> checkSlugAvailability(String slug);
}