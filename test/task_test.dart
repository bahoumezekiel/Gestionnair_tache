import 'package:gestion_taches/gestion_taches.dart';
import 'package:test/test.dart';

void main() {
  group('Priority', () {
    test('convertit une chaîne valide en énumération', () {
      expect(Priority.fromCode('high'), Priority.high);
      expect(Priority.fromCode('  MEDIUM '), Priority.medium);
    });

    test('rejette une priorité inconnue', () {
      expect(
        () => Priority.fromCode('urgente'),
        throwsA(isA<InvalidPriorityException>()),
      );
    });
  });

  group('Task', () {
    test('refuse un titre vide', () {
      expect(
        () => SimpleTask(id: '1', title: '   ', priority: Priority.low),
        throwsA(isA<InvalidTaskException>()),
      );
    });

    test('une tâche urgente force la priorité haute et surclasse une tâche '
        'simple de même priorité', () {
      final simple = SimpleTask(
        id: '1',
        title: 'Rédiger le rapport',
        priority: Priority.high,
      );
      final urgent = UrgentTask(id: '2', title: 'Corriger la panne');

      expect(urgent.priority, Priority.high);
      expect(urgent.urgencyScore, greaterThan(simple.urgencyScore));
      expect(urgent.compareTo(simple), lessThan(0));
    });

    test('interdit de terminer deux fois la même tâche', () {
      final task = SimpleTask(
        id: '1',
        title: 'Sauvegarder la base',
        priority: Priority.medium,
      );

      task.markAsDone();
      expect(task.isDone, isTrue);
      expect(task.markAsDone, throwsA(isA<TaskAlreadyDoneException>()));
    });

    test('détecte une échéance dépassée uniquement si la tâche est ouverte',
        () {
      final task = SimpleTask(
        id: '1',
        title: 'Payer la facture',
        priority: Priority.low,
        deadline: DateTime.now().subtract(const Duration(days: 2)),
      );

      expect(task.isOverdue, isTrue);
      task.markAsDone();
      expect(task.isOverdue, isFalse);
    });

    test('la sérialisation JSON conserve le type concret et les données', () {
      final original = UrgentTask(
        id: 'abc-123',
        title: 'Livrer le projet',
        deadline: DateTime(2030, 12, 24, 18, 30),
        escalationFactor: 3,
      );

      final restored = Task.fromJson(original.toJson());

      expect(restored, isA<UrgentTask>());
      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.deadline, original.deadline);
      expect(restored.priority, Priority.high);
      expect((restored as UrgentTask).escalationFactor, 3);
    });

    test('rejette un type de tâche inconnu dans le JSON', () {
      expect(
        () => Task.fromJson(<String, dynamic>{
          'id': '1',
          'type': 'mystere',
          'title': 'Tâche',
          'priority': 'low',
          'createdAt': DateTime.now().toIso8601String(),
          'isDone': false,
        }),
        throwsA(isA<StorageException>()),
      );
    });

    test('trie les tâches de la plus urgente à la moins urgente', () {
      final tasks = <Task>[
        SimpleTask(id: '1', title: 'Basse', priority: Priority.low),
        UrgentTask(id: '2', title: 'Urgente'),
        SimpleTask(id: '3', title: 'Moyenne', priority: Priority.medium),
      ]..sort();

      expect(tasks.map((task) => task.title).toList(), <String>[
        'Urgente',
        'Moyenne',
        'Basse',
      ]);
    });
  });
}
