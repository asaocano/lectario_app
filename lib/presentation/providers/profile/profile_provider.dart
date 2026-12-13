import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/auth/auth_repository_provider.dart';
import 'package:lectario_app/presentation/providers/library/bookshelf_provider.dart';
import 'package:lectario_app/presentation/providers/library/library_repository_provider.dart';
import 'package:lectario_app/presentation/providers/reviews/review_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';

/// Datos del usuario de la sesión. Se recarga al cambiar de sesión.
final profileProvider = FutureProvider.autoDispose<UserProfile>((ref) {
  ref.watch(authStatusProvider);
  return unwrapOrReport(
    ref.watch(errorHandlerProvider),
    ref.watch(authRepositoryProvider).getProfile(),
    fallback: 'No se pudo cargar tu perfil',
  );
}, retry: noRetry);

/// Cantidad de libros por sección. Se recarga cuando cambia la biblioteca.
final libraryStatsProvider = FutureProvider.autoDispose<LibraryStats>((ref) {
  ref.watch(authStatusProvider);
  ref.watch(libraryRevisionProvider);
  return unwrapOrReport(
    ref.watch(errorHandlerProvider),
    ref.watch(libraryRepositoryProvider).getStats(),
    fallback: 'No se pudieron cargar tus estadísticas',
  );
}, retry: noRetry);

/// Últimos 20 libros agregados a la biblioteca. Se recarga cuando cambia la biblioteca.
final recentActivityProvider =
    FutureProvider.autoDispose<List<LibraryActivity>>((ref) async {
      ref.watch(authStatusProvider);
      ref.watch(libraryRevisionProvider);
      final errorHandler = ref.watch(errorHandlerProvider);
      final reviews = ref.watch(reviewsRepositoryProvider);

      final library = unwrapOrReport(
        errorHandler,
        ref.watch(libraryRepositoryProvider).loadRecentActivity(limit: 20),
        fallback: 'No se pudo cargar tu actividad',
      );
      final reviewed = reviews.loadRecentReviews(limit: 20);

      final added = await library;
      // Sin las reseñas se avisa, pero el resto de la actividad se muestra
      final rated = (await reviewed).fold((failure) {
        errorHandler.report(
          failure,
          fallback: 'No se pudieron cargar tus reseñas',
        );
        return const <LibraryActivity>[];
      }, (items) => items);

      final all = [...added, ...rated]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return all.take(20).toList();
    }, retry: noRetry);
