import '../exceptions/task_exceptions.dart';
import '../models/priority.dart';
import '../models/task.dart';
import '../services/task_service.dart';
import 'console.dart';

/// Interface interactive de l'application.
///
/// La classe se contente d'orchestrer : elle lit les saisies, appelle le
/// [TaskService] et affiche les résultats. Aucune règle métier n'y figure.
class TaskManagerApp {
  /// Crée l'application au-dessus du [service] fourni.
  TaskManagerApp(
    this._service, {
    required this.storagePath,
    Console console = const Console(),
  }) : _console = console;

  final TaskService _service;
  final Console _console;

  /// Chemin du fichier de données, affiché au démarrage.
  final String storagePath;

  /// Lance la boucle principale jusqu'à ce que l'utilisateur quitte.
  Future<void> run() async {
    _console.title('Gestionnaire de tâches — Dart CLI');
    _console.hint('Fichier de données : $storagePath');

    var running = true;
    while (running) {
      _showMenu();
      final choice = _console.ask('Votre choix');
      if (choice == null) {
        break;
      }
      try {
        running = await _dispatch(choice);
      } on TaskManagerException catch (error) {
        _console.error(error.message);
      }
    }

    _console.info('\nÀ bientôt !');
  }

  void _showMenu() {
    _console.writeLine();
    _console.hint('-' * 46);
    _console.writeLine('1. Ajouter une tâche');
    _console.writeLine('2. Lister les tâches');
    _console.writeLine('3. Marquer une tâche comme terminée');
    _console.writeLine('4. Supprimer une tâche');
    _console.writeLine('5. Afficher les statistiques');
    _console.writeLine('0. Quitter');
    _console.hint('-' * 46);
  }

  /// Exécute l'action correspondant au [choice] et indique si la boucle
  /// principale doit continuer.
  Future<bool> _dispatch(String choice) async {
    switch (choice) {
      case '1':
        await _addTask();
      case '2':
        await _listTasks();
      case '3':
        await _markTaskAsDone();
      case '4':
        await _deleteTask();
      case '5':
        await _showStatistics();
      case '0':
        return false;
      default:
        _console.warning('Choix invalide : "$choice".');
    }
    return true;
  }

  Future<void> _addTask() async {
    _console.title('Nouvelle tâche');

    final title = _console.ask('Titre');
    if (title == null || title.isEmpty) {
      throw const InvalidTaskException('Le titre est obligatoire.');
    }

    final urgent = _console.confirm('Tâche urgente ?');
    var priority = Priority.high;
    if (!urgent) {
      _console.hint('Priorités disponibles : low, medium, high');
      final rawPriority = _console.ask('Priorité (défaut : medium)');
      priority = (rawPriority == null || rawPriority.isEmpty)
          ? Priority.medium
          : Priority.fromCode(rawPriority);
    }

    _console.hint('Format attendu : AAAA-MM-JJ ou AAAA-MM-JJ HH:MM');
    final rawDeadline = _console.ask('Échéance (laisser vide si aucune)');
    final deadline = _parseDeadline(rawDeadline);

    final task = await _service.addTask(
      title: title,
      priority: priority,
      deadline: deadline,
      urgent: urgent,
    );

    _console.success('Tâche ajoutée (identifiant : ${task.id}).');
  }

  Future<void> _listTasks() async {
    _console.title('Liste des tâches');
    _console.writeLine('1. Trier par ${SortCriterion.priority.label}');
    _console.writeLine('2. Trier par ${SortCriterion.deadline.label}');
    _console.writeLine('3. Trier par ${SortCriterion.creation.label}');
    _console.writeLine('4. Trier par ${SortCriterion.title.label}');

    final choice = _console.ask('Critère (défaut : 1)');
    final criterion = switch (choice) {
      '2' => SortCriterion.deadline,
      '3' => SortCriterion.creation,
      '4' => SortCriterion.title,
      _ => SortCriterion.priority,
    };

    final includeDone = _console.confirm(
      'Inclure les tâches terminées ?',
      defaultValue: true,
    );

    final tasks = await _service.listTasks(
      sortBy: criterion,
      includeDone: includeDone,
    );
    _renderTasks(tasks);
  }

  Future<void> _markTaskAsDone() async {
    _console.title('Terminer une tâche');
    final tasks = await _service.listTasks(includeDone: false);
    if (tasks.isEmpty) {
      _console.warning('Aucune tâche en cours.');
      return;
    }

    _renderTasks(tasks);
    final task = _selectTask(tasks);
    if (task == null) {
      return;
    }

    await _service.markAsDone(task.id);
    _console.success('Tâche « ${task.title} » terminée.');
  }

  Future<void> _deleteTask() async {
    _console.title('Supprimer une tâche');
    final tasks = await _service.listTasks();
    if (tasks.isEmpty) {
      _console.warning('Aucune tâche à supprimer.');
      return;
    }

    _renderTasks(tasks);
    final task = _selectTask(tasks);
    if (task == null) {
      return;
    }

    if (!_console.confirm('Confirmer la suppression de « ${task.title} » ?')) {
      _console.info('Suppression annulée.');
      return;
    }

    await _service.deleteTask(task.id);
    _console.success('Tâche supprimée.');
  }

  Future<void> _showStatistics() async {
    _console.title('Statistiques');
    final stats = await _service.statistics();
    _console.writeLine('Total          : ${stats.total}');
    _console.writeLine('Terminées      : ${stats.done}');
    _console.writeLine('En cours       : ${stats.pending}');
    _console.writeLine('En retard      : ${stats.overdue}');
    _console.writeLine(
      'Avancement     : ${stats.completionRate.toStringAsFixed(1)} %',
    );
  }

  /// Affiche la liste numérotée des [tasks].
  void _renderTasks(List<Task> tasks) {
    if (tasks.isEmpty) {
      _console.warning('Aucune tâche à afficher.');
      return;
    }

    _console.writeLine();
    _console.hint(
      '${_pad('N°', 4)}${_pad('ÉTAT', 6)}${_pad('TITRE', 30)}'
      '${_pad('PRIORITÉ', 10)}ÉCHÉANCE',
    );

    for (var index = 0; index < tasks.length; index++) {
      final task = tasks[index];
      final state = task.isDone ? '[x]' : '[ ]';
      final deadline = task.deadline == null
          ? '—'
          : '${_formatDate(task.deadline!)}${task.isOverdue ? ' (retard)' : ''}';

      _console.writeLine(
        '${_pad('${index + 1}', 4)}${_pad(state, 6)}'
        '${_pad('${task.badge} ${_truncate(task.title, 26)}', 30)}'
        '${_pad(task.priority.label, 10)}$deadline',
      );
    }
    _console.writeLine();
  }

  /// Demande à l'utilisateur de choisir une tâche par son numéro d'affichage.
  ///
  /// Retourne `null` si la saisie est vide, et lève une
  /// [InvalidTaskException] si le numéro est hors limites.
  Task? _selectTask(List<Task> tasks) {
    final input = _console.ask('Numéro de la tâche (vide pour annuler)');
    if (input == null || input.isEmpty) {
      _console.info('Opération annulée.');
      return null;
    }

    final index = int.tryParse(input);
    if (index == null || index < 1 || index > tasks.length) {
      throw InvalidTaskException(
        'Numéro invalide : saisir un nombre entre 1 et ${tasks.length}.',
      );
    }
    return tasks[index - 1];
  }

  /// Convertit une saisie utilisateur en [DateTime], ou `null` si elle est
  /// vide.
  DateTime? _parseDeadline(String? input) {
    if (input == null || input.isEmpty) {
      return null;
    }
    final normalized = input.replaceFirst(' ', 'T');
    final parsed = DateTime.tryParse(normalized);
    if (parsed == null) {
      throw InvalidTaskException(
        'Date illisible : "$input". Format attendu : AAAA-MM-JJ [HH:MM].',
      );
    }
    return parsed;
  }

  String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  String _pad(String value, int width) => value.padRight(width);

  String _truncate(String value, int maxLength) =>
      value.length <= maxLength ? value : '${value.substring(0, maxLength - 1)}…';
}
