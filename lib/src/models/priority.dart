import '../exceptions/task_exceptions.dart';

/// Niveaux de priorité applicables à une tâche.
///
/// Chaque valeur porte un [weight] numérique utilisé pour le tri, un [code]
/// technique utilisé dans le JSON et une [label] affichée à l'utilisateur.
enum Priority {
  /// Priorité basse.
  low(1, 'low', 'Basse'),

  /// Priorité moyenne (valeur par défaut).
  medium(2, 'medium', 'Moyenne'),

  /// Priorité haute.
  high(3, 'high', 'Haute');

  const Priority(this.weight, this.code, this.label);

  /// Poids numérique croissant, utilisé par les algorithmes de tri.
  final int weight;

  /// Code technique persisté dans le fichier JSON.
  final String code;

  /// Libellé francophone affiché dans la console.
  final String label;

  /// Convertit un [value] textuel (`low`, `medium`, `high`) en [Priority].
  ///
  /// La casse et les espaces superflus sont ignorés.
  /// Lève une [InvalidPriorityException] si la valeur est inconnue.
  static Priority fromCode(String value) {
    final normalized = value.trim().toLowerCase();
    for (final priority in Priority.values) {
      if (priority.code == normalized) {
        return priority;
      }
    }
    throw InvalidPriorityException(value);
  }

  @override
  String toString() => label;
}
