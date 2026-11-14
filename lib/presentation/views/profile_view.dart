import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/utils/time_ago.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  /// Pull to refresh: vuelve a pedir datos del usuario, métricas y actividad.
  /// Los errores no se propagan: cada sección ya muestra su propio estado de error.
  Future<void> _refresh(WidgetRef ref) async {
    try {
      await Future.wait([
        ref.refresh(profileProvider.future),
        ref.refresh(libraryStatsProvider.future),
        ref.refresh(recentActivityProvider.future),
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
    final textStyles = Theme.of(context).textTheme;

    final profile = ref.watch(profileProvider);
    final stats = ref.watch(libraryStatsProvider).asData?.value;

    // Mientras carga (o si falla) las cifras se muestran como '-'
    String count(int? value) => value?.toString() ?? '-';

    // Al reactivar las reseñas y la meta: length: 2 y descomentar sus bloques
    return DefaultTabController(
      length: 1,
      child: Scaffold(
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
          // Acepta el arrastre vertical tanto del encabezado como de la lista
          // de actividad (la horizontal del TabBarView se ignora)
          notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
          onRefresh: () => _refresh(ref),
          child: NestedScrollView(
            // Permite el gesto aunque el contenido sea corto
            physics: const AlwaysScrollableScrollPhysics(),
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        // Avatar y datos del usuario (API: GET users/profile)
                        ...profile.when(
                          data: (user) => [
                            CircleAvatar(
                              radius: 50,
                              backgroundColor: colors.primary.withAlpha(30),
                              child: Text(
                                user.initial,
                                style: textStyles.headlineLarge?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              user.fullName,
                              style: textStyles.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@${user.slug}',
                              style: textStyles.bodyMedium?.copyWith(
                                color: colors.primary,
                              ),
                            ),
                            if (user.createdAt != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Miembro desde ${TimeAgo.monthYear(user.createdAt!)}',
                                style: textStyles.bodySmall?.copyWith(
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ],
                          loading: () => [
                            const SizedBox(
                              height: 100,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ],
                          error: (_, _) => [
                            CircleAvatar(
                              radius: 50,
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
                        const SizedBox(height: 24),

                        // Tarjetas de métricas (API: GET library/stats)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _StatCard(
                              title: count(stats?.read),
                              subtitle: 'Libros Leídos',
                            ),
                            _StatCard(
                              title: count(stats?.favorites),
                              subtitle: 'Favoritos',
                            ),
                            _StatCard(
                              title: count(stats?.wantToRead),
                              subtitle: 'Por leer',
                            ),
                            // TODO(reseñas): cuando existan las reseñas
                            // const _StatCard(title: '12', subtitle: 'Reseñas'),
                          ],
                        ),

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
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      */
                      ],
                    ),
                  ),
                ),
                // Pestañas (Tabs) fijas. De momento solo Actividad.
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      labelColor: colors.primary,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: colors.primary,
                      tabs: const [
                        Tab(text: 'Actividad'),
                        // TODO(reseñas): Tab(text: 'Reseñas'),
                      ],
                    ),
                  ),
                ),
              ];
            },
            body: const TabBarView(
              children: [
                _UserActivityList(),
                // TODO(reseñas): _UserReviewsList(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Widget auxiliar para las tarjetas de estadísticas
class _StatCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const _StatCard({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          border: Border.all(color: colors.outline.withAlpha(50)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// Delegate implementado correctamente para fijar el TabBar bajo el NestedScrollView
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _SliverAppBarDelegate oldDelegate) {
    return _tabBar != oldDelegate._tabBar;
  }
}

// Actividad: últimos 20 libros agregados a la biblioteca (API: GET library?limit=20)
class _UserActivityList extends ConsumerWidget {
  const _UserActivityList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(recentActivityProvider);

    return activity.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No se pudo cargar tu actividad'),
            TextButton(
              onPressed: () => ref.invalidate(recentActivityProvider),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Aún no tienes actividad. Agrega libros a tu biblioteca y aparecerán aquí.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          );
        }

        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          itemCount: items.length,
          itemBuilder: (context, index) => _ActivityTile(item: items[index]),
        );
      },
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final LibraryActivity item;

  const _ActivityTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final cover = item.book.coverUrl;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      onTap: () => context.push('/home/0/book/', extra: item.book),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 45,
          height: 65,
          child: cover == null
              ? Container(
                  color: Colors.grey.withAlpha(50),
                  child: const Icon(Icons.book, size: 20),
                )
              : Image.network(
                  cover,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: Colors.grey.withAlpha(50),
                    child: const Icon(Icons.book, size: 20),
                  ),
                ),
        ),
      ),
      title: Text(
        item.book.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        'Agregado a "${item.statusName}" • ${TimeAgo.since(item.createdAt)}',
      ),
    );
  }
}

// TODO(reseñas): pestaña de reseñas, comentada hasta definir la funcionalidad.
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
