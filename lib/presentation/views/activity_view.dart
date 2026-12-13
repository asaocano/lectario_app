import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/config/theme/app_theme.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/shared/custom_appbar.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';
import 'package:lectario_app/utils/time_ago.dart';

/// Pantalla inicial: saludo, el último movimiento y la actividad reciente.
///
/// Incluye los libros que el propio usuario agregó a su biblioteca y sus
/// reseñas; la API todavía no tiene actividad de otros lectores.
class ActivityView extends ConsumerWidget {
  const ActivityView({super.key});

  /// El error no se propaga: la pantalla ya lo muestra.
  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(recentActivityProvider);
      await ref.read(recentActivityProvider.future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(recentActivityProvider);
    final user = ref.watch(profileProvider).value;

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: CustomScrollView(
        // Permite deslizar para recargar aunque el contenido sea corto
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            elevation: 0,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            flexibleSpace: FlexibleSpaceBar(
              title: CustomAppbar(
                // Hasta que cargue el perfil se muestra el nombre de la sección
                title: user == null || user.firstName.isEmpty
                    ? 'Inicio'
                    : 'Hola, ${user.firstName}',
                large: true,
              ),
              titlePadding: EdgeInsets.zero,
            ),
          ),
          activity.when(
            // Al cambiar la biblioteca se conserva la lista mientras recarga
            skipLoadingOnReload: true,
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => _Message(
              icon: Icons.cloud_off_rounded,
              text: 'No se pudo cargar tu actividad',
              actionLabel: 'Reintentar',
              onAction: () => ref.invalidate(recentActivityProvider),
            ),
            data: (items) => items.isEmpty
                ? _Message(
                    icon: Icons.auto_stories_outlined,
                    text:
                        'No hay actividad reciente. Explora libros nuevos para comenzar',
                    actionLabel: 'Descubrir libros',
                    onAction: () => context.go('/home/1'),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(
                          child: _FeaturedBook(item: items.first),
                        ),
                        // La lista es el historial completo: incluye también
                        // el movimiento destacado
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(4, 24, 4, 4),
                            child: Text(
                              'Tu actividad',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ),
                        SliverList.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, index) =>
                              _ActivityRow(item: items[index]),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Aviso a pantalla completa con una acción (sin actividad o error).
class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  const _Message({
    required this.icon,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

/// El movimiento más reciente, en grande.
class _FeaturedBook extends StatelessWidget {
  final LibraryActivity item;

  const _FeaturedBook({required this.item});

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;

    // Verde de la marca en ambos modos, así que el texto es siempre claro
    return Material(
      color: AppTheme.green,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/home/0/book/', extra: item.book),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _Cover(book: item.book, width: 96),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.isReview
                          ? 'Tu última reseña'
                          : 'Lo último que agregaste',
                      style: textStyles.labelMedium?.copyWith(
                        color: AppTheme.amber,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.book.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.titleLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (item.rating case final rating?) ...[
                      _RatingStars(rating: rating, size: 18),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      '${item.action} · ${TimeAgo.since(item.createdAt)}',
                      style: textStyles.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila compacta: portada, libro, y en qué sección quedó y cuándo.
class _ActivityRow extends StatelessWidget {
  final LibraryActivity item;

  const _ActivityRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = Theme.of(context).textTheme;
    final muted = colors.onSurfaceVariant;

    final (icon, iconColor) = switch (item.statusId) {
      1 => (Icons.bookmark_add_rounded, Colors.orange),
      2 => (Icons.favorite, Colors.red),
      3 => (Icons.bookmark_added, Colors.green),
      _ when item.isReview => (Icons.rate_review_rounded, colors.primary),
      _ => (Icons.bookmark, muted),
    };

    return InkWell(
      onTap: () => context.push('/home/0/book/', extra: item.book),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Row(
          children: [
            _Cover(book: item.book, width: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles.titleMedium,
                  ),
                  Text(
                    item.book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles.bodySmall?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(icon, size: 14, color: iconColor),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${item.action} · '
                          '${TimeAgo.since(item.createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.labelSmall?.copyWith(color: muted),
                        ),
                      ),
                    ],
                  ),
                  if (item.rating case final rating?) ...[
                    const SizedBox(height: 4),
                    _RatingStars(rating: rating, size: 14),
                  ],
                  if (item.comment.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '“${item.comment}”',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Puntaje de una reseña como estrellas, de solo lectura.
class _RatingStars extends StatelessWidget {
  final int rating;
  final double size;

  const _RatingStars({required this.rating, required this.size});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$rating de 5 estrellas',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var value = 1; value <= 5; value++)
            Icon(
              value <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: AppTheme.amber,
            ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final BookPreview book;
  final double width;

  const _Cover({required this.book, required this.width});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: width,
        height: width * 1.5,
        child: RemoteImage(book.coverUrl),
      ),
    );
  }
}
