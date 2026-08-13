// ============================================================================
// repository_test.dart
//
// Tests unitaires du projet, écrits avec le package "test".
// Pour les lancer : dart test
//
// Chaque test crée son propre fichier JSON temporaire (dans setUp) et le
// supprime après coup (dans tearDown), pour que les tests ne se marchent
// pas dessus et ne polluent pas le vrai fichier data/tasks.json.
// ============================================================================

import 'dart:io';

import 'package:test/test.dart';

import '../lib/repository.dart';
import '../lib/task.dart';
import '../lib/exceptions.dart';

void main() {
  late TaskRepository repository;
  const testFilePath = 'data/test_tasks.json';

  setUp(() {
    // Un nouveau dépôt "propre" avant chaque test.
    repository = TaskRepository(testFilePath);
  });

  tearDown(() {
    // On nettoie le fichier de test s'il a été créé, pour ne rien
    // laisser traîner sur le disque entre deux exécutions des tests.
    final file = File(testFilePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  });

  group('Ajout de tâches', () {
    test('ajouter une tâche normale l\'insère dans la liste', () {
      final tache = TacheNormale(
        id: 1,
        titre: 'Réviser Dart',
        priorite: Priorite.moyenne,
      );

      repository.add(tache);

      expect(repository.tasks.length, 1);
      expect(repository.tasks.first.titre, 'Réviser Dart');
    });

    test('ajouter une tâche avec un titre vide lève une exception', () {
      final tache = TacheNormale(
        id: 1,
        titre: '   ', // uniquement des espaces -> considéré comme vide
        priorite: Priorite.faible,
      );

      // expect(..., throwsA(...)) vérifie qu'un appel lève bien
      // le type d'exception attendu.
      expect(
        () => repository.add(tache),
        throwsA(isA<DonneesInvalidesException>()),
      );
    });
  });

  group('Suppression de tâches', () {
    test('supprimer une tâche existante la retire de la liste', () {
      repository.add(
        TacheNormale(id: 1, titre: 'Tâche à supprimer', priorite: Priorite.faible),
      );

      repository.delete(1);

      expect(repository.tasks, isEmpty);
    });

    test('supprimer une tâche inexistante lève une exception', () {
      expect(
        () => repository.delete(999),
        throwsA(isA<TacheNonTrouveeException>()),
      );
    });
  });

  group('Terminer une tâche', () {
    test('complete() marque bien la tâche comme terminée', () {
      repository.add(
        TacheNormale(id: 1, titre: 'À terminer', priorite: Priorite.moyenne),
      );

      repository.complete(1);

      expect(repository.tasks.first.terminee, isTrue);
    });

    test('complete() sur un id inconnu lève une exception', () {
      expect(
        () => repository.complete(42),
        throwsA(isA<TacheNonTrouveeException>()),
      );
    });
  });

  group('Tri des tâches', () {
    test('sortByPriority() trie de la priorité la plus haute à la plus basse', () {
      repository.add(TacheNormale(id: 1, titre: 'Basse', priorite: Priorite.faible));
      repository.add(TacheUrgente(id: 2, titre: 'Urgente'));
      repository.add(TacheNormale(id: 3, titre: 'Moyenne', priorite: Priorite.moyenne));

      repository.sortByPriority();

      expect(repository.tasks.map((t) => t.priorite), [
        Priorite.elevee,
        Priorite.moyenne,
        Priorite.faible,
      ]);
    });
  });

  group('Héritage et polymorphisme', () {
    test('TacheUrgente a toujours la priorité "elevee"', () {
      final tache = TacheUrgente(id: 1, titre: 'Urgent');

      expect(tache.priorite, Priorite.elevee);
      expect(tache.type, 'urgente');
    });
  });

  group('Persistance JSON', () {
    test('save() puis load() restituent les mêmes tâches', () {
      repository.add(
        TacheNormale(id: 1, titre: 'Persistée', priorite: Priorite.elevee),
      );

      // On recrée un dépôt "vierge" pointant vers le même fichier,
      // pour vérifier que load() relit bien ce que save() a écrit.
      final nouveauRepository = TaskRepository(testFilePath);
      nouveauRepository.load();

      expect(nouveauRepository.tasks.length, 1);
      expect(nouveauRepository.tasks.first.titre, 'Persistée');
    });
  });
}
