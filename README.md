# Gestion des tâches — CLI Dart

Application en ligne de commande écrite en **Dart pur** (sans Flutter) pour
gérer une liste de tâches, avec sauvegarde locale au format JSON.

## Prérequis

- [Dart SDK](https://dart.dev/get-dart) installé (`dart --version` doit
  fonctionner).

## Installation

```bash
git clone <url-de-ce-depot>
cd gestion_taches
dart pub get
```

## Lancer l'application

```bash
dart run bin/main.dart
```

Un menu s'affiche dans le terminal :

```
===== GESTION DES TACHES =====
1. Ajouter une tâche
2. Afficher les tâches
3. Terminer une tâche
4. Supprimer une tâche
5. Quitter
```

Les tâches sont automatiquement sauvegardées dans `data/tasks.json` à
chaque ajout, suppression ou changement de statut, et sont rechargées au
démarrage suivant de l'application.

## Lancer les tests

```bash
dart test
```

Les tests utilisent leur propre fichier (`data/test_tasks.json`) et le
suppriment après exécution : ils n'interfèrent pas avec vos vraies données.

## Structure du projet

```
gestion_taches/
├── bin/
│   └── main.dart           # Point d'entrée CLI (menu, saisie utilisateur)
├── lib/
│   ├── task.dart            # Tache (classe abstraite), TacheNormale, TacheUrgente
│   ├── repository.dart      # Repository<T> (générique) + TaskRepository
│   └── exceptions.dart      # Exceptions personnalisées
├── test/
│   └── repository_test.dart # 9 tests unitaires
├── data/
│   └── tasks.json           # Créé automatiquement au premier lancement
└── pubspec.yaml
```

## Où trouver chaque exigence technique dans le code

| Exigence                          | Où                                                              |
|------------------------------------|------------------------------------------------------------------|
| Classe abstraite + héritage        | `Tache` (abstraite) → `TacheNormale`, `TacheUrgente` (`lib/task.dart`) |
| Interface implémentée              | `TacheInterface` implémentée par `Tache` ; `Repository<T>` implémentée par `TaskRepository` |
| Generics                           | `abstract class Repository<T>` (`lib/repository.dart`)          |
| Exceptions personnalisées          | `TacheNonTrouveeException`, `DonneesInvalidesException` (`lib/exceptions.dart`), levées dans `repository.dart` et attrapées dans `bin/main.dart` |
| Persistance JSON                   | `TaskRepository.save()` / `.load()` (`lib/repository.dart`)     |
| Tests unitaires (≥ 5)              | `test/repository_test.dart` (9 tests, package `test`)           |

## Fonctionnalités

- Ajouter une tâche (titre, priorité faible/moyenne/elevee, échéance optionnelle)
- Afficher toutes les tâches, avec tri au choix par priorité ou par date
- Marquer une tâche comme terminée
- Supprimer une tâche
- Sauvegarde/chargement automatique dans `data/tasks.json`
