import 'dart:io';

import 'package:gestion_taches/gestion_taches.dart';
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late TaskRepository repository;
  late TaskService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('task_service_test_');
    repository = TaskRepository.atPath('${tempDir.path}/tasks.json');
    service = TaskService(repository);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('TaskService', () {
    test('crée une tâche simple avec la priorité demandée', () async {
      final task = await service.addTask(
        title: '  Réviser les tests  ',
        priority: Priority.low,
      );

      expect(task, isA<SimpleTask>());
      expect(task.title, 'Réviser les tests');
      expect(task.priority, Priority.low);
      expect(task.isDone, isFalse);
      expect(await repository.count(), 1);
    });

    test('crée une tâche urgente quand le drapeau est activé', () async {
      final task = await service.addTask(title: 'Incident serveur', urgent: true);

      expect(task, isA<UrgentTask>());
      expect(task.priority, Priority.high);
    });

    test('refuse une échéance située dans le passé', () async {
      await expectLater(
        service.addTask(
          title: 'Trop tard',
          deadline: DateTime.now().subtract(const Duration(hours: 1)),
        ),
        throwsA(isA<InvalidTaskException>()),
      );
    });

    test('trie les tâches par priorité décroissante', () async {
      await service.addTask(title: 'Basse', priority: Priority.low);
      await service.addTask(title: 'Haute', priority: Priority.high);
      await service.addTask(title: 'Moyenne', priority: Priority.medium);

      final tasks = await service.listTasks();

      expect(tasks.map((task) => task.title).toList(), <String>[
        'Haute',
        'Moyenne',
        'Basse',
      ]);
    });

    test('trie par échéance et place les tâches sans date à la fin', () async {
      final now = DateTime.now();
      await service.addTask(title: 'Sans date', priority: Priority.high);
      await service.addTask(
        title: 'Dans 10 jours',
        deadline: now.add(const Duration(days: 10)),
      );
      await service.addTask(
        title: 'Demain',
        deadline: now.add(const Duration(days: 1)),
      );

      final tasks = await service.listTasks(sortBy: SortCriterion.deadline);

      expect(tasks.map((task) => task.title).toList(), <String>[
        'Demain',
        'Dans 10 jours',
        'Sans date',
      ]);
    });

    test('marque une tâche comme terminée et persiste le changement',
        () async {
      final task = await service.addTask(title: 'Rendre le devoir');

      await service.markAsDone(task.id);

      repository.invalidateCache();
      expect((await repository.findById(task.id)).isDone, isTrue);
      expect(await service.listTasks(includeDone: false), isEmpty);
    });

    test('refuse de terminer une tâche inconnue', () async {
      await expectLater(
        service.markAsDone('identifiant-absent'),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('supprime une tâche et retourne celle qui a été retirée', () async {
      final task = await service.addTask(title: 'Nettoyer le dépôt');

      final deleted = await service.deleteTask(task.id);

      expect(deleted.id, task.id);
      expect(await repository.count(), 0);
    });

    test('calcule les statistiques du carnet de tâches', () async {
      final first = await service.addTask(title: 'Tâche 1');
      await service.addTask(title: 'Tâche 2');
      await service.markAsDone(first.id);

      final stats = await service.statistics();

      expect(stats.total, 2);
      expect(stats.done, 1);
      expect(stats.pending, 1);
      expect(stats.completionRate, 50.0);
    });
  });
}
