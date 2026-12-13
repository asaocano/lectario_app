import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/entities/review.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/providers/reviews/review_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';

/// Abre el modal para crear, editar o eliminar la reseña de [bookId].
/// [current] es la reseña que ya existe, o `null` si se va a crear.
Future<void> showReviewSheet(
  BuildContext context, {
  required int bookId,
  required String bookTitle,
  Review? current,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) =>
        ReviewSheet(bookId: bookId, bookTitle: bookTitle, current: current),
  );
}

class ReviewSheet extends ConsumerStatefulWidget {
  final int bookId;
  final String bookTitle;
  final Review? current;

  const ReviewSheet({
    super.key,
    required this.bookId,
    required this.bookTitle,
    this.current,
  });

  @override
  ConsumerState<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<ReviewSheet> {
  late int _rating = widget.current?.rating ?? 0;
  late final _comment = TextEditingController(text: widget.current?.comment);
  bool _busy = false;

  bool get _isEditing => widget.current != null;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// Ejecuta [request]; si sale bien refresca la reseña y cierra el modal.
  Future<void> _run<T>(
    Result<T> Function() request,
    String done,
    String fallback,
  ) async {
    setState(() => _busy = true);
    final result = await request();
    if (!mounted) return;

    result.fold(
      (failure) {
        ref.read(errorHandlerProvider).report(failure, fallback: fallback);
        setState(() => _busy = false);
      },
      (_) {
        ref.invalidate(myReviewProvider(widget.bookId));
        ref.invalidate(recentActivityProvider);
        Navigator.of(context).pop();
        AppToast.success(done);
      },
    );
  }

  Future<void> _save() => _run(
    () => ref
        .read(reviewsRepositoryProvider)
        .saveReview(widget.bookId, rating: _rating, comment: _comment.text),
    _isEditing ? 'Reseña actualizada' : 'Reseña guardada',
    'No se pudo guardar tu reseña',
  );

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar tu reseña?'),
        content: const Text(
          'Se borrarán tu puntaje y tu opinión. Podrás reseñar este libro de '
          'nuevo cuando quieras.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _run(
      () => ref.read(reviewsRepositoryProvider).deleteReview(widget.bookId),
      'Reseña eliminada',
      'No se pudo eliminar tu reseña',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = Theme.of(context).textTheme;

    return Padding(
      // Sube con el teclado
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Tu reseña' : 'Reseña este libro',
              textAlign: TextAlign.center,
              style: textStyles.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              widget.bookTitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _Stars(
              rating: _rating,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _rating = value),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _comment,
              enabled: !_busy,
              maxLines: 6,
              minLines: 4,
              maxLength: Review.maxCommentLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Tu opinión (opcional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              // El puntaje es obligatorio
              onPressed: _rating == 0 || _busy ? null : _save,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Guardar reseña'),
            ),
            if (_isEditing)
              TextButton(
                onPressed: _busy ? null : _delete,
                style: TextButton.styleFrom(foregroundColor: colors.error),
                child: const Text('Eliminar reseña'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cinco estrellas; la tocada define el puntaje. Con [onChanged] nulo no
/// responden.
class _Stars extends StatelessWidget {
  final int rating;
  final ValueChanged<int>? onChanged;

  const _Stars({required this.rating, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var value = 1; value <= 5; value++)
          Semantics(
            button: true,
            selected: value == rating,
            label: value == 1 ? '1 estrella' : '$value estrellas',
            child: ExcludeSemantics(
              child: IconButton(
                iconSize: 40,
                onPressed: onChanged == null ? null : () => onChanged!(value),
                icon: Icon(
                  value <= rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: value <= rating
                      ? const Color(0xFFE8A317)
                      : Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
