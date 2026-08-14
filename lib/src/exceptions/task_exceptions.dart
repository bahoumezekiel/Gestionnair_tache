/// Exceptions métier de l'application.
///
/// Toutes les erreurs prévisibles du domaine héritent de
/// [TaskManagerException], ce qui permet à la couche CLI de les intercepter
/// en un seul point sans masquer les erreurs de programmation.
library;

/// Classe de base scellée de toutes les exceptions du domaine.
///
/// Le mot-clé `sealed` garantit que la liste des sous-types est fermée :
/// le compilateur peut donc vérifier l'exhaustivité d'un `switch` sur une
/// exception interceptée.
sealed class TaskManagerException implements Exception {
  /// Crée une exception portant un [message] destiné à l'utilisateur final.
  const TaskManagerException(this.message);

  /// Message lisible, rédigé pour être affiché directement dans la console.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Levée lorsqu'aucune tâche ne correspond à l'identifiant demandé.
final class TaskNotFoundException extends TaskManagerException {
  /// Crée l'exception pour l'identifiant [id] introuvable.
  TaskNotFoundException(this.id)
      : super('Aucune tâche ne correspond à l\'identifiant "$id".');

  /// Identifiant recherché sans succès.
  final String id;
}

/// Levée lorsqu'on tente d'enregistrer deux entités avec le même identifiant.
final class DuplicateTaskException extends TaskManagerException {
  /// Crée l'exception pour l'identifiant [id] déjà présent.
  DuplicateTaskException(this.id)
      : super('Une tâche possède déjà l\'identifiant "$id".');

  /// Identifiant en conflit.
  final String id;
}

/// Levée lorsque les données fournies pour construire une tâche sont invalides.
final class InvalidTaskException extends TaskManagerException {
  /// Crée l'exception avec le [message] de validation correspondant.
  const InvalidTaskException(super.message);
}

/// Levée lorsqu'une priorité saisie ne correspond à aucune valeur connue.
final class InvalidPriorityException extends TaskManagerException {
  /// Crée l'exception pour la valeur brute [value] refusée.
  InvalidPriorityException(this.value)
      : super('Priorité inconnue : "$value". '
            'Valeurs acceptées : low, medium, high.');

  /// Valeur saisie par l'utilisateur.
  final String value;
}

/// Levée lorsqu'on termine une tâche déjà marquée comme faite.
final class TaskAlreadyDoneException extends TaskManagerException {
  /// Crée l'exception pour la tâche [id] déjà terminée.
  TaskAlreadyDoneException(this.id)
      : super('La tâche "$id" est déjà marquée comme terminée.');

  /// Identifiant de la tâche concernée.
  final String id;
}

/// Levée lorsque la lecture ou l'écriture du fichier de persistance échoue.
final class StorageException extends TaskManagerException {
  /// Crée l'exception de stockage avec le [message] détaillant la cause.
  const StorageException(super.message);
}
