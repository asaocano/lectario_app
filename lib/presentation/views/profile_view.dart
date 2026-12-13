import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lectario_app/config/theme/app_theme.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/library/bookshelf_provider.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';
import 'package:lectario_app/utils/time_ago.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  /// Pull to refresh: vuelve a pedir datos del usuario y métricas.
  /// Los errores no se propagan: ya se avisan con el manejador global.
  Future<void> _refresh(WidgetRef ref) async {
    try {
      await Future.wait([
        ref.refresh(profileProvider.future),
        ref.refresh(libraryStatsProvider.future),
        ref.read(bookshelfProvider.notifier).refresh(),
      ]);
    } catch (_) {}
  }

  void _showSettingsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.logout, color: colors.error),
                title: Text(
                  'Cerrar sesión',
                  style: TextStyle(color: colors.error),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Cerrar sesión'),
                      content: const Text('¿Seguro que quieres cerrar sesión?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Cancelar'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text('Cerrar sesión'),
                        ),
                      ],
                    ),
                  );
                  // El redirect de go_router lleva a /login al quedar unauthenticated
                  if (confirm == true) {
                    ref.read(authProvider.notifier).logout();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    final profile = ref.watch(profileProvider);
    final stats = ref.watch(libraryStatsProvider).asData?.value;

    final library = ref.watch(bookshelfProvider);
    final authors = _topAuthors([
      ...library.favorites,
      ...library.read,
      ...library.wantToRead,
    ]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _showSettingsSheet(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          // Permite el gesto aunque el contenido sea corto
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Column(
              children: [
                // Avatar y datos del usuario (API: GET users/profile)
                profile.when(
                  data: (user) => _Header(user: user),
                  loading: () => const SizedBox(
                    height: 72,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: colors.primary.withAlpha(30),
                        child: const Icon(Icons.person_off_outlined),
                      ),
                      const SizedBox(height: 12),
                      const Text('No se pudo cargar tu perfil'),
                      TextButton(
                        onPressed: () => ref.invalidate(profileProvider),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Métricas (API: GET library/stats)
                // TODO(reseñas): sumar las reseñas cuando existan
                _ReadingSummary(stats: stats),

                if (library.favorites.isNotEmpty) ...[
                  const _SectionTitle('Tus favoritos'),
                  _FavoritesRow(books: library.favorites),
                ],
                if (authors.isNotEmpty) ...[
                  const _SectionTitle('Tus autores'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final author in authors)
                          _AuthorTag(name: author.name, id: author.id),
                      ],
                    ),
                  ),
                ],

                // TODO(meta): barra de progreso de la meta de lectura anual.
                // Pendiente de definir cómo funcionarán las metas.
                /*
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withAlpha(100),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Meta: 100 libros',
                          style: textStyles.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '78/100',
                          style: textStyles.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: 0.78,
                        minHeight: 8,
                        backgroundColor: colors.surface,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '78% completado este año',
                      style: textStyles.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              */
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Los autores con más libros en la biblioteca cargada, del más al menos leído.
/// [id] es `null` si el libro no trae el autor del catálogo.
List<({String name, int? id})> _topAuthors(
  List<BookPreview> books, {
  int limit = 6,
}) {
  final counts = <({String name, int? id}), int>{};
  for (final book in books) {
    counts.update(
      (name: book.author, id: book.authorId),
      (value) => value + 1,
      ifAbsent: () => 1,
    );
  }
  final authors = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  return authors.take(limit).toList();
}

class _Header extends StatelessWidget {
  final UserProfile user;

  const _Header({required this.user});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = Theme.of(context).textTheme;

    return Row(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: colors.secondaryContainer,
          child: Text(
            user.initial,
            style: textStyles.headlineMedium?.copyWith(
              color: colors.onSecondaryContainer,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.fullName, style: textStyles.titleLarge),
              Text(
                '@${user.slug}',
                style: textStyles.bodyMedium?.copyWith(color: colors.primary),
              ),
              if (user.createdAt != null)
                Text(
                  'Miembro desde ${TimeAgo.monthYear(user.createdAt!)}',
                  style: textStyles.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Los libros leídos como cifra protagonista; debajo, el resto.
class _ReadingSummary extends StatelessWidget {
  /// `null` mientras carga (o si falla): las cifras se muestran como '-'.
  final LibraryStats? stats;

  const _ReadingSummary({required this.stats});

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;
    final favorites = stats?.favorites;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.green,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stats?.read.toString() ?? '-',
            // En Inter: las cifras grandes de Fraunces se leen raras
            style: GoogleFonts.inter(
              textStyle: textStyles.displayLarge,
              fontWeight: FontWeight.w700,
              color: AppTheme.amber,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stats?.read == 1 ? 'libro leído' : 'libros leídos',
            style: textStyles.titleMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            '${favorites ?? '-'} ${favorites == 1 ? 'favorito' : 'favoritos'}'
            ' · ${stats?.wantToRead ?? '-'} por leer',
            style: textStyles.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _FavoritesRow extends StatelessWidget {
  final List<BookPreview> books;

  const _FavoritesRow({required this.books});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final book = books[index];
          return Semantics(
            button: true,
            label: '${book.title}, ${book.author}',
            child: GestureDetector(
              onTap: () => context.push('/home/0/book/', extra: book),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 100, child: RemoteImage(book.coverUrl)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Etiqueta de un autor. Con [id] se puede tocar para abrir su página, y lo
/// indica con el borde de color y la flecha; sin él es solo texto.
class _AuthorTag extends StatelessWidget {
  final String name;
  final int? id;

  const _AuthorTag({required this.name, required this.id});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final id = this.id;
    final label = Text(name, style: Theme.of(context).textTheme.labelLarge);

    if (id == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(
          color: colors.surfaceContainer,
          shape: const StadiumBorder(),
        ),
        child: label,
      );
    }

    return Semantics(
      container: true,
      button: true,
      label: 'Ver a $name',
      child: ExcludeSemantics(
        child: Material(
          color: colors.surfaceContainer,
          shape: StadiumBorder(
            side: BorderSide(color: colors.primary.withValues(alpha: 0.5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/author/$id'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: label),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// TODO(reseñas): lista de reseñas, comentada hasta definir la funcionalidad.
/*
// Contenido de ejemplo para la pestaña de Reseñas
class _UserReviewsList extends StatelessWidget {
  const _UserReviewsList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fahrenheit 451',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              Row(
                children: List.generate(
                  5,
                  (starIndex) =>
                      const Icon(Icons.star, size: 16, color: Colors.amber),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Una novela distópica fascinante que te hace reflexionar sobre el valor de la lectura y el conocimiento en la sociedad actual...',
                style: TextStyle(color: Colors.grey),
              ),
              const Divider(height: 24),
            ],
          ),
        );
      },
    );
  }
}
*/
