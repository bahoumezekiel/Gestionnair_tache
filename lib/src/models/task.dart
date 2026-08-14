import '../exceptions/task_exceptions.dart';
import 'entity.dart';
import 'priority.dart';

/// Représentation abstraite d'une tâche.
///
/// [Task] centralise l'état et les règles communes à toutes les tâches
/// (validation du titre, sérialisation, comparaison) et délègue aux
/// sous-classes le calcul de l'urgence ainsi que leur identité d'affichage.
///
/// Elle implémente trois contrats :
/// * [Entity] — donc [Identifiable] et [JsonSerializable] ;
/// * [Comparable] — pour permettre `list.sort()` sans comparateur explicite.
abstract class Task implements Entity, Comparable<Task> {
  /// Construit une tâche et valide immédiatement ses invariants.
  ///
  /// Lève une [InvalidTaskException] si le titre est vide ou uniquement
  /// composé d'espaces.
  Task({
    required this.id,
    required this.title,
    required this.priority,
    this.deadline,
    DateTime? createdAt,
    bool isDone = false,
  })  : createdAt = createdAt ?? DateTime.now(),
        _isDone = isDone {
    if (id.trim().isEmpty) {
      throw const InvalidTaskException(
        'L\'identifiant d\'une tâche ne peut pas être vide.',
      );
    }
    if (title.trim().isEmpty) {
      throw const InvalidTaskException(
        'Le titre d\'une tâche ne peut pas être vide.',
      );
    }
  }

  /// Reconstruit la sous-classe appropriée à partir de sa forme JSON.
  ///
  /// Le champ `type` sert de discriminant : `simple` produit une [SimpleTask],
  /// `urgent` une [UrgentTask]. Toute donnée corrompue déclenche une
  /// [StorageException] afin que l'appelant distingue une erreur de fichier
  /// d'une erreur de saisie.
  factory Task.fromJson(Map<String, dynamic> json) {
    try {
      final type = json['type'] as String? ?? SimpleTask.typeName;
      final rawDeadline = json['deadline'] as String?;
      final id = json['id'] as String;
      final title = json['title'] as String;
      final deadline = rawDeadline == null ? null : DateTime.parse(rawDeadline);
      final createdAt = DateTime.parse(json['createdAt'] as String);
      final isDone = json['isDone'] as bool? ?? false;

      return switch (type) {
        UrgentTask.typeName => UrgentTask(
            id: id,
            title: title,
            deadline: deadline,
            createdAt: createdAt,
            isDone: isDone,
            escalationFactor: (json['escalationFactor'] as num?)?.toInt() ??
                UrgentTask.defaultEscalationFactor,
          ),
        SimpleTask.typeName => SimpleTask(
            id: id,
            title: title,
            priority: Priority.fromCode(json['priority'] as String),
            deadline: deadline,
            createdAt: createdAt,
            isDone: isDone,
          ),
        _ => throw StorageException('Type de tâche inconnu : "$type".'),
      };
    } on TaskManagerException {
      rethrow;
    } catch (error) {
      throw StorageException('Tâche illisible dans le fichier : $error');
    }
  }

  @override
  final String id;

  /// Intitulé de la tâche.
  final String title;

  /// Niveau de priorité retenu pour la tâche.
  final Priority priority;

  /// Échéance facultative de la tâche.
  final DateTime? deadline;

  /// Date de création, fixée automatiquement si elle n'est pas fournie.
  final DateTime createdAt;

  bool _isDone;

  /// Indique si la tâche a été accomplie.
  bool get isDone => _isDone;

  /// Discriminant persisté dans le JSON, propre à chaque sous-classe.
  String get type;

  /// Symbole court affiché devant la tâche dans la console.
  String get badge;

  /// Score d'urgence calculé différemment par chaque sous-classe.
  ///
  /// Plus le score est élevé, plus la tâche remonte dans la liste triée.
  int get urgencyScore;

  /// Indique si l'échéance est dépassée alors que la tâche reste ouverte.
  bool get isOverdue =>
      !_isDone && deadline != null && deadline!.isBefore(DateTime.now());

  /// Temps restant avant l'échéance, ou `null` si aucune échéance n'existe.
  Duration? get remainingTime => deadline?.difference(DateTime.now());

  /// Marque la tâche comme terminée.
  ///
  /// Lève une [TaskAlreadyDoneException] si elle l'était déjà, afin que
  /// l'interface puisse signaler l'action redondante.
  void markAsDone() {
    if (_isDone) {
      throw TaskAlreadyDoneException(id);
    }
    _isDone = true;
  }

  /// Rouvre une tâche précédemment terminée.
  void reopen() => _isDone = false;

  /// Ordonne les tâches de la plus urgente à la moins urgente.
  ///
  /// À urgence égale, la tâche créée en premier passe devant.
  @override
  int compareTo(Task other) {
    final byUrgency = other.urgencyScore.compareTo(urgencyScore);
    if (byUrgency != 0) {
      return byUrgency;
    }
    return createdAt.compareTo(other.createdAt);
  }

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'type': type,
        'title': title,
        'priority': priority.code,
        'deadline': deadline?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'isDone': _isDone,
      };

  @override
  String toString() => '$runtimeType($id, $title, ${priority.code})';
}

/// Tâche ordinaire dont la priorité est choisie librement par l'utilisateur.
final class SimpleTask extends Task {
  /// Construit une tâche simple.
  SimpleTask({
    required super.id,
    required super.title,
    required super.priority,
    super.deadline,
    super.createdAt,
    super.isDone,
  });

  /// Discriminant JSON de ce type de tâche.
  static const String typeName = 'simple';

  @override
  String get type => typeName;

  @override
  String get badge => '*';

  /// Le score dérive de la priorité, majoré si l'échéance approche ou est
  /// dépassée.
  @override
  int get urgencyScore {
    var score = priority.weight * 10;
    if (isOverdue) {
      score += 15;
    } else {
      final remaining = remainingTime;
      if (remaining != null && remaining.inHours <= 24) {
        score += 5;
      }
    }
    return score;
  }
}

/// Tâche critique dont la priorité est forcée à [Priority.high].
///
/// Elle illustre l'héritage : le constructeur restreint un champ du parent et
/// les getters redéfinis amplifient le score d'urgence ainsi que la
/// sérialisation, qui reçoit un champ supplémentaire.
final class UrgentTask extends Task {
  /// Construit une tâche urgente.
  ///
  /// Lève une [InvalidTaskException] si [escalationFactor] est inférieur à 1.
  UrgentTask({
    required String id,
    required String title,
    DateTime? deadline,
    DateTime? createdAt,
    bool isDone = false,
    this.escalationFactor = defaultEscalationFactor,
  }) : super(
          id: id,
          title: title,
          priority: Priority.high,
          deadline: deadline,
          createdAt: createdAt,
          isDone: isDone,
        ) {
    if (escalationFactor < 1) {
      throw const InvalidTaskException(
        'Le facteur d\'escalade doit être supérieur ou égal à 1.',
      );
    }
  }

  /// Discriminant JSON de ce type de tâche.
  static const String typeName = 'urgent';

  /// Facteur d'escalade appliqué par défaut.
  static const int defaultEscalationFactor = 2;

  /// Multiplicateur appliqué au score d'urgence de base.
  final int escalationFactor;

  @override
  String get type => typeName;

  @override
  String get badge => '!';

  /// Le score dépasse toujours celui d'une tâche simple de priorité haute.
  @override
  int get urgencyScore {
    final base = priority.weight * 10 * escalationFactor;
    return isOverdue ? base + 30 : base;
  }

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        ...super.toJson(),
        'escalationFactor': escalationFactor,
      };
}
