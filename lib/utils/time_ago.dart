/// Fechas en formato relativo en español ("Hace 2 días") y "Miembro desde".
class TimeAgo {
  TimeAgo._();

  static const _months = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  /// "Hace un momento", "Hace 5 minutos", "Hace 2 días"...
  static String since(DateTime date, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(date);

    if (diff.inMinutes < 1) return 'Hace un momento';
    if (diff.inMinutes < 60) return 'Hace ${_plural(diff.inMinutes, 'minuto')}';
    if (diff.inHours < 24) return 'Hace ${_plural(diff.inHours, 'hora')}';
    if (diff.inDays < 30) return 'Hace ${_plural(diff.inDays, 'día')}';
    if (diff.inDays < 365) return 'Hace ${_plural(diff.inDays ~/ 30, 'mes', 'meses')}';
    return 'Hace ${_plural(diff.inDays ~/ 365, 'año')}';
  }

  /// "noviembre de 2026"
  static String monthYear(DateTime date) =>
      '${_months[date.month - 1]} de ${date.year}';

  static String _plural(int n, String singular, [String? plural]) =>
      n == 1 ? '1 $singular' : '$n ${plural ?? '${singular}s'}';
}
