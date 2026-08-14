import 'dart:io';

import '../models/task.dart';
import 'json_file_repository.dart';

/// Dépôt spécialisé dans la persistance des [Task].
///
/// Il spécialise le dépôt générique en fixant le type manipulé et la fabrique
/// de désérialisation, puis ajoute quelques requêtes propres au domaine.
class TaskRepository extends JsonFileRepository<Task> {
  /// Crée un dépôt écrivant dans le [file] fourni.
  TaskRepository(File file) : super(file: file, fromJson: Task.fromJson);

  /// Crée un dépôt à partir d'un chemin de fichier.
  factory TaskRepository.atPath(String path) => TaskRepository(File(path));

  /// Retourne uniquement les tâches encore ouvertes.
  Future<List<Task>> findPending() async {
    final tasks = await findAll();
    return tasks.where((task) => !task.isDone).toList();
  }

  /// Retourne uniquement les tâches dont l'échéance est dépassée.
  Future<List<Task>> findOverdue() async {
    final tasks = await findAll();
    return tasks.where((task) => task.isOverdue).toList();
  }
}
