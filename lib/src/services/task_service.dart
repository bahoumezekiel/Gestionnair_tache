import 'dart:math';

import '../exceptions/task_exceptions.dart';
import '../models/priority.dart';
import '../models/task.dart';
import '../repositories/repository.dart';

/// Critères de tri proposés lors de l'affichage de la liste des tâches.
enum SortCriterion {
  /// Tri par urgence décroissante (priorité et échéance combinées).
  priority('Priorité'),

  /// Tri par échéance croissante, les tâches sans échéance en dernier.
  deadline('Échéance'),

  /// Tri par date de création croissante.
  creation('Date de création'),

  /// Tri alphabétique sur le titre.
  title('Titre');

  const SortCriterion(this.label);

  /// Libellé affiché dans le menu.
  final String label;
}

/// Statistiques agrégées sur l'ensemble des tâches.
class TaskStats {
  /// Crée un instantané statistique.
  const TaskStats({
    required this.total,
    required this.done,
    required this.overdue,
  });

  /// Nombre total de tâches.
  final int total;

  /// Nombre de tâches terminées.
  final int done;

  /// Nombre de tâches en retard.
  final int overdue;

  /// Nombre de tâches encore ouvertes.
  int get pending => total - done;

  /// Pourcentage d'avancement, entre 0 et 100.
  double get completionRate => total == 0 ? 0 : (done / total) * 100;
}

/// Couche métier de l'application.
///
/// Le service ne connaît que l'abstraction [Repository] : il pourrait donc
/// fonctionner avec un dépôt en mémoire, une base SQLite ou une API distante
/// sans qu'aucune ligne ne change ici.
class TaskService {
  /// Crée le service au-dessus du [repository] fourni.
  TaskService(this._repository, {Random? random})
      : _random = random ?? Random();

  final Repository<Task> _repository;
  final Random _random;

  /// Ajoute une tâche et la persiste immédiatement.
  ///
  /// Si [urgent] vaut `true`, une [UrgentTask] est créée et la priorité passée
  /// en argument est ignorée au profit de [Priority.high].
  /// Lève une [InvalidTaskException] si l'échéance est antérieure à maintenant.
  Future<Task> addTask({
    required String title,
    Priority priority = Priority.medium,
    DateTime? deadline,
    bool urgent = false,
  }) async {
    if (deadline != null && deadline.isBefore(DateTime.now())) {
      throw const InvalidTaskException(
        'L\'échéance doit être postérieure à la date du jour.',
      );
    }

    final id = _generateId();
    final task = urgent
        ? UrgentTask(id: id, title: title.trim(), deadline: deadline)
        : SimpleTask(
            id: id,
            title: title.trim(),
            priority: priority,
            deadline: deadline,
          );

    return _repository.add(task);
  }

  /// Retourne les tâches triées selon [sortBy].
  ///
  /// Lorsque [includeDone] vaut `false`, les tâches terminées sont exclues.
  Future<List<Task>> listTasks({
    SortCriterion sortBy = SortCriterion.priority,
    bool includeDone = true,
  }) async {
    final tasks = await _repository.findAll();
    final result = includeDone
        ? tasks.toList()
        : tasks.where((task) => !task.isDone).toList();

    switch (sortBy) {
      case SortCriterion.priority:
        result.sort();
      case SortCriterion.deadline:
        result.sort(_compareByDeadline);
      case SortCriterion.creation:
        result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case SortCriterion.title:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }

    return result;
  }

  /// Retourne la tâche identifiée par [id].
  Future<Task> getTask(String id) => _repository.findById(id);

  /// Marque la tâche [id] comme terminée et persiste le changement.
  ///
  /// Lève une [TaskNotFoundException] si l'identifiant est inconnu et une
  /// [TaskAlreadyDoneException] si la tâche était déjà close.
  Future<Task> markAsDone(String id) async {
    final task = await _repository.findById(id);
    task.markAsDone();
    return _repository.update(task);
  }

  /// Rouvre la tâche [id] précédemment terminée.
  Future<Task> reopenTask(String id) async {
    final task = await _repository.findById(id);
    task.reopen();
    return _repository.update(task);
  }

  /// Supprime la tâche [id] et retourne la tâche supprimée.
  Future<Task> deleteTask(String id) async {
    final task = await _repository.findById(id);
    await _repository.delete(id);
    return task;
  }

  /// Calcule les statistiques globales du carnet de tâches.
  Future<TaskStats> statistics() async {
    final tasks = await _repository.findAll();
    return TaskStats(
      total: tasks.length,
      done: tasks.where((task) => task.isDone).length,
      overdue: tasks.where((task) => task.isOverdue).length,
    );
  }

  /// Compare deux tâches par échéance, celles sans date passant en dernier.
  int _compareByDeadline(Task a, Task b) {
    final first = a.deadline;
    final second = b.deadline;
    if (first == null && second == null) {
      return a.compareTo(b);
    }
    if (first == null) {
      return 1;
    }
    if (second == null) {
      return -1;
    }
    final byDate = first.compareTo(second);
    return byDate != 0 ? byDate : a.compareTo(b);
  }

  /// Génère un identifiant court, trié chronologiquement et sans collision
  /// pratique : horodatage en base 36 suivi d'un suffixe aléatoire.
  String _generateId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final suffix = _random.nextInt(1679616).toRadixString(36).padLeft(4, '0');
    return '$timestamp-$suffix';
  }
}
