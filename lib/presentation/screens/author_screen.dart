import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/presentation/providers/authors/author_page_provider.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';

/// Resumen de un autor con lo que hay en el catálogo: foto, fechas,
/// biografía y una selección de sus libros.
class AuthorScreen extends ConsumerWidget {
  static const String name = 'author-screen';

  final int authorId;

  const AuthorScreen({super.key, required this.authorId});

  /// El error no se propaga: la pantalla ya lo muestra.
  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(authorPageProvider(authorId));
    ref.invalidate(authorPageBooksProvider(authorId));
    try {
      await Future.wait([
        ref.read(authorPageProvider(authorId).future),
        ref.read(authorPageBooksProvider(authorId).future),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final author = ref.watch(authorPageProvider(authorId));

    return Scaffold(
      appBar: AppBar(),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            ...author.when(
              skipLoadingOnReload: true,
              loading: () => const [
                Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (_, _) => [
                _Retry(
                  text: 'No se pudo cargar al autor',
                  onRetry: () => ref.invalidate(authorPageProvider(authorId)),
                ),
              ],
              data: (data) => [
                _Header(author: data),
                _Biography(text: data.biography),
                _Books(authorId: authorId, authorName: data.name),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Author author;

  const _Header({required this.author});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = Theme.of(context).textTheme;

    Widget date(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label $value',
              style: textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(40),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: RemoteImage(
              author.photoUrl,
              width: 128,
              height: 128,
              fallbackIcon: Icons.person,
              // Wikimedia pide identificar al cliente (el navegador no
              // permite cambiar este encabezado)
              headers: kIsWeb
                  ? null
                  : const {'User-Agent': 'book-catalog-client/1.0'},
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          author.name,
          textAlign: TextAlign.center,
          style: textStyles.headlineSmall,
        ),
        if (author.fullName.isNotEmpty && author.fullName != author.name)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              author.fullName,
              textAlign: TextAlign.center,
              style: textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        if (author.birthDate.isNotEmpty)
          date(Icons.cake_outlined, 'Nació el', author.birthDate),
        if (author.deathDate.isNotEmpty)
          date(Icons.history_edu_outlined, 'Falleció el', author.deathDate),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

/// Biografía que se pliega cuando es larga.
class _Biography extends StatefulWidget {
  final String text;

  const _Biography({required this.text});

  @override
  State<_Biography> createState() => _BiographyState();
}

class _BiographyState extends State<_Biography> {
  static const _foldedLines = 6;
  static const _longText = 300;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLong = widget.text.length > _longText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Biografía'),
        if (widget.text.isEmpty)
          Text(
            'Aún no tenemos la biografía de este autor.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          )
        else ...[
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.topCenter,
            child: Text(
              widget.text,
              maxLines: _expanded || !isLong ? null : _foldedLines,
              overflow: TextOverflow.fade,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ),
          if (isLong)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? 'Mostrar menos' : 'Leer más'),
              ),
            ),
        ],
      ],
    );
  }
}

class _Books extends ConsumerWidget {
  final int authorId;
  final String authorName;

  const _Books({required this.authorId, required this.authorName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books = ref.watch(authorPageBooksProvider(authorId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('Libros de $authorName'),
        ...books.when(
          skipLoadingOnReload: true,
          loading: () => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (_, _) => [
            _Retry(
              text: 'No se pudieron cargar sus libros',
              onRetry: () => ref.invalidate(authorPageBooksProvider(authorId)),
            ),
          ],
          data: (list) => [
            if (list.isEmpty)
              Text(
                'Todavía no hay libros de este autor en el catálogo.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: list.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  // Portada 2:3 más dos líneas de texto
                  childAspectRatio: 0.5,
                ),
                itemBuilder: (_, index) => _BookTile(book: list[index]),
              ),
          ],
        ),
      ],
    );
  }
}

class _BookTile extends StatelessWidget {
  final BookPreview book;

  const _BookTile({required this.book});

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: book.title,
      child: GestureDetector(
        onTap: () => context.push('/home/0/book/', extra: book),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: RemoteImage(
                  book.coverUrl,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textStyles.labelMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  final String text;
  final VoidCallback onRetry;

  const _Retry({required this.text, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        spacing: 16,
        children: [
          Text(text, textAlign: TextAlign.center),
          FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
