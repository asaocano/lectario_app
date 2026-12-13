import 'package:lectario_app/domain/entities/author.dart';

class AuthorMapper {
  static Author fromJson(Map<String, dynamic> json) => Author(
    id: json['id'] as int,
    name: json['name'] as String,
    fullName: json['fullName'] as String? ?? '',
    birthDate: json['birthDate'] as String? ?? '',
    deathDate: json['deathDate'] as String? ?? '',
    biography: json['biography'] as String? ?? '',
    photoUrl: json['photoUrl'] as String?,
  );
}
