import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/constants/environment.dart';
import 'package:lectario_app/data/datasources/library/library_datasource_impl.dart';
import 'package:lectario_app/data/repositories/library/library_repository_impl.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';
import 'package:lectario_app/presentation/providers/network/api_client_provider.dart';

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepositoryImpl(
    datasource: LibraryDatasourceImpl(
      apiClient: ref.watch(apiClientProvider(Environment.lectarioApi)),
    ),
  );
});
