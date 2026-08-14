import 'dart:io';

import 'package:gestion_taches/gestion_taches.dart';
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late File storageFile;
  late TaskRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('task_manager_test_');
    storageFile = File('${tempDir.path}/tasks.json');
    repository = TaskRepository(storageFile);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Task buildTask(String id, {String title = 'Tâche'}) =>
      SimpleTask(id: id, title: title, priority: Priority.medium);

  group('TaskRepository', () {
    test('retourne une liste vide quand le fichier n\'existe pas', () async {
      expect(await repository.findAll(), isEmpty);
      expect(await repository.count(), 0);
    });

    test('écrit sur le disque et relit les données depuis un nouveau dépôt',
        () async {
      await repository.add(buildTask('1', title: 'Préparer la soutenance'));

      expect(storageFile.existsSync(), isTrue);

      final other = TaskRepository(storageFile);
      final tasks = await other.findAll();

      expect(tasks, hasLength(1));
      expect(tasks.single.title, 'Préparer la soutenance');
      expect(tasks.single, isA<SimpleTask>());
    });

    test('refuse deux entités portant le même identifiant', () async {
      await repository.add(buildTask('1'));

      await expectLater(
        repository.add(buildTask('1')),
        throwsA(isA<DuplicateTaskException>()),
      );
    });

    test('lève une exception dédiée quand l\'identifiant est inconnu',
        () async {
      await expectLater(
        repository.findById('inexistant'),
        throwsA(isA<TaskNotFoundException>()),
      );
      await expectLater(
        repository.delete('inexistant'),
        throwsA(isA<TaskNotFoundException>()),
      );
    });

    test('met à jour puis supprime une entité existante', () async {
      final task = await repository.add(buildTask('1'));
      task.markAsDone();
      await repository.update(task);

      final reloaded = TaskRepository(storageFile);
      expect((await reloaded.findById('1')).isDone, isTrue);
      expect(await reloaded.exists('1'), isTrue);

      await reloaded.delete('1');
      expect(await reloaded.count(), 0);
      expect(await reloaded.exists('1'), isFalse);
    });

    test('signale un fichier JSON corrompu', () async {
      await storageFile.writeAsString('{ ceci n\'est pas du JSON');

      await expectLater(
        repository.findAll(),
        throwsA(isA<StorageException>()),
      );
    });

    test('filtre les tâches en cours et les tâches en retard', () async {
      final done = buildTask('1', title: 'Terminée')..markAsDone();
      await repository.add(done);
      await repository.add(buildTask('2', title: 'En cours'));
      await repository.add(
        SimpleTask(
          id: '3',
          title: 'En retard',
          priority: Priority.high,
          deadline: DateTime.now().subtract(const Duration(days: 1)),
        ),
      );

      expect(await repository.findPending(), hasLength(2));
      expect((await repository.findOverdue()).single.id, '3');
    });
  });
}
