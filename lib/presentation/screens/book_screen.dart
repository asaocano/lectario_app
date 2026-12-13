import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/config/theme/app_theme.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/enums/bookshelf_status.dart';
import 'package:lectario_app/presentation/providers/books/book_details_provider.dart';
import 'package:lectario_app/presentation/providers/library/bookshelf_provider.dart';
import 'package:lectario_app/presentation/providers/reviews/review_provider.dart';
import 'package:lectario_app/presentation/widgets/book_details/book_details.dart';
import 'package:lectario_app/presentation/widgets/review/review_sheet.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';

class BookScreen extends StatelessWidget {
  static String name = "book-screen";
  const BookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final preview = GoRouterState.of(context).extra as BookPreview;

    return Scaffold(
      floatingActionButton: _ReviewButton(preview: preview),
      body: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          Consumer(
            builder: (context, ref, _) {
              // La ficha completa puede traer el título y la portada en español
              final detail = ref.watch(bookDetailsProvider).book?.preview;
              return _CustomSliverAppBar(
                preview: detail?.id == preview.id ? detail! : preview,
              );
            },
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BookActions(preview: preview),
                BookDetailsSection(preview: preview),
                // Espacio para que el botón flotante no tape el final
                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón flotante para reseñar el libro, o para ver y editar la reseña que el
/// usuario ya hizo. Hasta saber si ya existe una no se ofrece, porque al
/// guardar se podría pisar sin querer.
class _ReviewButton extends ConsumerWidget {
  final BookPreview preview;

  const _ReviewButton({required this.preview});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final review = ref.watch(myReviewProvider(preview.id));

    // Con error se avisó al usuario; el botón permite volver a intentarlo
    if (review.hasError && !review.isLoading) {
      return FloatingActionButton.extended(
        heroTag: 'review',
        onPressed: () => ref.invalidate(myReviewProvider(preview.id)),
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Reintentar reseña'),
      );
    }
    if (!review.hasValue) return const SizedBox.shrink();

    final current = review.requireValue;
    return FloatingActionButton.extended(
      heroTag: 'review',
      onPressed: () => showReviewSheet(
        context,
        bookId: preview.id,
        bookTitle: preview.title,
        current: current,
      ),
      icon: Icon(
        current == null ? Icons.star_outline_rounded : Icons.star_rounded,
      ),
      label: Text(
        current == null ? 'Reseñar' : 'Tu reseña · ${current.rating}',
      ),
    );
  }
}

/// Componente de UI que genera una cabecera colapsable y dinámica para la
/// pantalla de detalles de un libro en la aplicación "Lectario".
///
/// Reemplaza los degradados planos por un diseño envolvente (*Full-Bleed*)
/// que duplica la portada del libro: una versión en pantalla completa con
/// desenfoque gaussiano para el fondo y una versión nítida en el centro
/// que simula un libro físico con relieve tridimensional.
class _CustomSliverAppBar extends ConsumerWidget {
  /// Modelo de datos que provee la información del libro,
  /// incluyendo el título, autor y la URL de la portada ([coverUrl]).
  final BookPreview preview;

  const _CustomSliverAppBar({required this.preview});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. DIMENSIONES Y URL BASE
    // Se extrae el tamaño de la pantalla para realizar cálculos de altura proporcionales.
    final size = MediaQuery.of(context).size;

    return SliverAppBar(
      // Establece que la cabecera ocupará el 45% del alto total de la pantalla al abrirse.
      expandedHeight: size.height * 0.45,
      // Define el color por defecto (blanco) para los elementos del sistema como la flecha de volver.
      // foregroundColor: Colors.white,
      // Hace transparente el fondo nativo del AppBar para que no tape las capas del Stack inferior.
      backgroundColor: Colors.transparent,
      // Remueve las sombras predeterminadas de la barra cuando está expandida o colapsada.
      elevation: 0,
      scrolledUnderElevation: 0,
      // La portada siempre es oscura arriba: hora y batería en claro
      systemOverlayStyle: SystemUiOverlayStyle.light,
      // Mantiene la barra fija en la parte superior como un contenedor compacto al hacer scroll vertical.
      pinned: true,
      //Desaparecen los botones de navegación y los tabs toman ese espacio disponible para que no se empalmen
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        // LayoutBuilder nos da acceso a 'constraints.maxHeight' para saber cuántos píxeles
        // mide la cabecera en tiempo real mientras el usuario hace scroll.
        background: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              alignment: AlignmentDirectional.center,
              children: [
                // ====================================================================
                // CAPA 1: PORTADA EN ESPACIO COMPLETO CON DESENFOQUE REAL (BLUR)
                // ====================================================================
                // ImageFiltered debe envolver directamente a la imagen para que
                // el motor gráfico aplique el desenfoque sobre los píxeles reales de la portada.
                Positioned.fill(
                  child: ImageFiltered(
                    // Aplica un desenfoque gaussiano homogéneo de 12.0 en los ejes X e Y.
                    imageFilter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
                    child: RemoteImage(
                      preview.coverUrl,
                      // Estira, escala y corta la portada para rellenar el 100% del fondo.
                      fit: BoxFit.cover,
                      loading: const SizedBox(),
                    ),
                  ),
                ),

                // ====================================================================
                // CAPA 2: FILTRO OSCURO DE CONTRASTE Y ACCESIBILIDAD (SIN DEPRECATED)
                // ====================================================================
                // Se reemplaza '.withOpacity(0.25)' por un color ARGB entero directo.
                // El canal Alfa en 64 equivale al 25% de opacidad (255 * 0.25). Esto evita
                // ralentizaciones en la GPU y asegura que los textos/iconos blancos resalten.
                Positioned.fill(
                  child: Container(color: const Color.fromARGB(64, 0, 0, 0)),
                ),

                // ====================================================================
                // CAPA 3: PORTADA CENTRAL EN RELIEVE TRIDIMENSIONAL
                // ====================================================================
                // Posiciona la portada real flotando sobre el fondo difuminado.
                Positioned(
                  // Desplaza la miniatura hacia abajo un 12% de la altura total disponible.
                  top: constraints.maxHeight * 0.12,
                  child: Container(
                    // La altura de la miniatura escala dinámicamente al 50% del alto de la cabecera.
                    height: constraints.maxHeight * 0.50,
                    decoration: BoxDecoration(
                      // Borde perimetral blanco de 1.5px al 90% de opacidad (Alfa: 230).
                      // Emula el marco de luz de un libro físico y delimita la portada del fondo.
                      border: Border.all(
                        color: const Color.fromARGB(230, 255, 255, 255),
                        width: 1.5,
                      ),
                      // Sombra compacta al 35% de opacidad (Alfa: 89) empujada 5px hacia abajo.
                      // Genera un efecto óptico de elevación o profundidad en la interfaz.
                      boxShadow: [
                        BoxShadow(
                          color: const Color.fromARGB(89, 0, 0, 0),
                          blurRadius: 10,
                          spreadRadius: 1,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: RemoteImage(
                      preview.coverUrl,
                      // Fuerza a que la imagen se muestre completa sin recortes involuntarios.
                      fit: BoxFit.contain,
                      loading: const SizedBox(),
                    ),
                  ),
                ),

                // ====================================================================
                // CAPA 4: DEGRADADO DE FUSIÓN INFERIOR CON EL FONDO DE LA APP
                // ====================================================================
                // Aplica una transición degradada para unir el SliverAppBar con el cuerpo inferior.
                // Los 'stops [0.6, 0.95]' indican que el fondo es 100% transparente hasta el
                // primer 60% de altura, y se oscurece gradualmente hasta llegar al 95%.
                SizedBox.expand(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.6, 0.95],
                        colors: [
                          Colors.transparent,
                          // Color oscuro base de tu app (ej. #090D16 con un Alfa de 242 para 95% opacidad).
                          AppTheme.ink.withAlpha(242),
                        ],
                      ),
                    ),
                  ),
                ),

                // ====================================================================
                // CAPA 5: COMPOSICIÓN DE TEXTOS DE DATOS (TÍTULO Y AUTOR)
                // ====================================================================
                // Fija la sección informativa al fondo de la cabecera dejando 20px de margen inferior
                // y márgenes simétricos a los lados para evitar que los textos toquen los bordes.
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: Column(
                    mainAxisSize: MainAxisSize
                        .min, // Se encoge para ocupar solo el espacio del texto.
                    children: [
                      // TEXTO DEL TÍTULO PRINCIPAL
                      Text(
                        preview.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: Colors.white),
                        // CONTROL DE OVERFLOW: Si el título es muy largo, se restringe a 2 líneas
                        // y el excedente se corta inyectando tres puntos suspensivos (...) automáticamente.
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(
                        height: 6,
                      ), // Separación controlada entre el título y el autor.
                      // TEXTO DEL NOMBRE DEL AUTOR
                      Text(
                        preview.author,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          // Se aplica .withAlpha(204) que equivale a 80% de opacidad para jerarquía visual.
                          color: Colors.white.withAlpha(204),
                          letterSpacing: 0.3,
                        ),
                        // CONTROL DE OVERFLOW: El autor se limita estrictamente a una sola línea.
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // ====================================================================
                // CAPA 6: BOTÓN DE REGRESO FIJO EN LA POSICIÓN SUPERIOR IZQUIERDA
                // ====================================================================
                //Como se quitó de forma automática, hay que volverlo a agregar de forma estática
                //para que aparezca cuando la portada vuelva a estar disponible
                Positioned(
                  top: 0,
                  left: 0,
                  child: SafeArea(
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BookActions extends ConsumerWidget {
  final BookPreview preview;
  const _BookActions({required this.preview});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookshelfState = ref.watch(bookshelfProvider);
    final bookshelfNotifier = ref.read(bookshelfProvider.notifier);

    // Primero lo que ya está cargado en las listas; si el libro no aparece ahí
    // (las listas están paginadas) se usa el estatus que reporta la API
    int? localStatus() {
      if (bookshelfState.wantToRead.any((b) => b.id == preview.id)) return 1;
      if (bookshelfState.favorites.any((b) => b.id == preview.id)) return 2;
      if (bookshelfState.read.any((b) => b.id == preview.id)) return 3;
      return null;
    }

    final status =
        localStatus() ?? ref.watch(bookLibraryStatusProvider(preview.id)).value;

    final isInWant = status == BookshelfStatus.wantToRead.value;
    final isFavorite = status == BookshelfStatus.favorite.value;
    final isRead = status == BookshelfStatus.read.value;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        decoration: BoxDecoration(
          color: Colors.grey.withAlpha(20),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildActionItem(
                icon: isInWant
                    ? Icons.bookmark_add_rounded
                    : Icons.bookmark_add_outlined,
                label: "Quiero leer",
                color: Colors.orange,
                onTap: () => bookshelfNotifier.toogleBook(
                  preview,
                  BookshelfStatus.wantToRead.value,
                ),
              ),
            ),
            Container(height: 35, width: 2, color: Colors.grey.withAlpha(20)),
            Expanded(
              child: _buildActionItem(
                icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                label: "Favorito",
                color: Colors.red,
                onTap: () => bookshelfNotifier.toogleBook(
                  preview,
                  BookshelfStatus.favorite.value,
                ),
              ),
            ),
            Container(height: 35, width: 2, color: Colors.grey.withAlpha(20)),
            Expanded(
              child: _buildActionItem(
                icon: isRead
                    ? Icons.bookmark_added
                    : Icons.bookmark_added_outlined,
                label: "Leído",
                color: Colors.green,
                onTap: () => bookshelfNotifier.toogleBook(
                  preview,
                  BookshelfStatus.read.value,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
