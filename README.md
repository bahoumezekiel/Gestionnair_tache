# Gestion de tâches — CLI Dart

Gestionnaire de tâches en ligne de commande écrit en **Dart pur** (aucune dépendance à Flutter). L'application permet d'ajouter, lister, terminer et supprimer des tâches, avec une persistance dans un fichier JSON local.

Le projet sert de démonstration des piliers du langage : classes abstraites et héritage, interfaces, généricité, exceptions personnalisées et tests unitaires.

## Sommaire

- [Fonctionnalités](#fonctionnalités)
- [Prérequis](#prérequis)
- [Installation](#installation)
- [Lancer l'application](#lancer-lapplication)
- [Lancer les tests](#lancer-les-tests)
- [Architecture](#architecture)
- [Choix techniques](#choix-techniques)
- [Format des données](#format-des-données)

## Fonctionnalités

- **Ajouter une tâche** : titre, priorité (`low`, `medium`, `high`) et échéance facultative. Une tâche peut être déclarée urgente, ce qui force sa priorité au niveau maximal.
- **Lister les tâches** avec quatre critères de tri : urgence, échéance, date de création ou titre. Les tâches terminées peuvent être masquées.
- **Marquer une tâche comme terminée**, avec refus explicite si elle l'était déjà.
- **Supprimer une tâche** après confirmation.
- **Statistiques** : nombre de tâches totales, terminées, en cours, en retard et taux d'avancement.
- **Persistance automatique** dans un fichier JSON après chaque écriture.

## Prérequis

Le SDK Dart 3.5 ou supérieur doit être installé. La commande suivante permet de vérifier la version disponible :

```bash
dart --version
```

L'installation du SDK est décrite sur [dart.dev/get-dart](https://dart.dev/get-dart).

## Installation

```bash
git clone https://github.com/<votre-compte>/gestion_taches.git
cd gestion_taches
dart pub get
```

## Lancer l'application

```bash
dart run bin/gestion_taches.dart
```

Par défaut, les données sont enregistrées dans `data/tasks.json`, créé automatiquement au premier enregistrement. Un autre emplacement peut être fourni en argument :

```bash
dart run bin/gestion_taches.dart --file=/chemin/vers/mes_taches.json
```

Un exécutable natif peut également être compilé :

```bash
dart compile exe bin/gestion_taches.dart -o gestion_taches
./gestion_taches
```

### Aperçu d'une session

```
==================================
  GESTIONNAIRE DE TÂCHES — DART CLI
==================================
Fichier de données : data/tasks.json

----------------------------------------------
1. Ajouter une tâche
2. Lister les tâches
3. Marquer une tâche comme terminée
4. Supprimer une tâche
5. Afficher les statistiques
0. Quitter
----------------------------------------------
Votre choix : 2

N°  ÉTAT  TITRE                         PRIORITÉ  ÉCHÉANCE
1   [ ]   ! Corriger la panne serveur   Haute     15/08/2026 08:00 (retard)
2   [ ]   * Préparer la soutenance      Haute     20/08/2026 10:00
3   [x]   * Réviser les tests           Moyenne   —
```

## Lancer les tests

La suite compte vingt-cinq tests répartis en trois fichiers (modèles, dépôt, service) :

```bash
dart test
```

Pour un rapport détaillé test par test :

```bash
dart test --reporter=expanded
```

L'analyse statique et le formatage se vérifient avec :

```bash
dart analyze
dart format --output=none --set-exit-if-changed .
```

Ces trois commandes sont également exécutées automatiquement par le workflow d'intégration continue défini dans `.github/workflows/dart.yml`.

## Architecture

Le projet suit une séparation stricte en couches : les modèles ignorent la persistance, le dépôt ignore les règles métier, et l'interface console ignore la façon dont les données sont stockées.

```
.
├── bin/
│   └── gestion_taches.dart            Point d'entrée exécutable
├── lib/
│   ├── gestion_taches.dart            API publique du package (exports)
│   └── src/
│       ├── cli/
│       │   ├── console.dart           Entrées-sorties console
│       │   └── task_manager_app.dart  Boucle interactive et menus
│       ├── exceptions/
│       │   └── task_exceptions.dart   Hiérarchie d'exceptions métier
│       ├── models/
│       │   ├── entity.dart            Interfaces Identifiable / JsonSerializable
│       │   ├── priority.dart          Énumération des priorités
│       │   └── task.dart              Task, SimpleTask, UrgentTask
│       ├── repositories/
│       │   ├── repository.dart            Contrat générique Repository<T>
│       │   ├── json_file_repository.dart  Implémentation fichier JSON
│       │   └── task_repository.dart       Dépôt spécialisé pour les tâches
│       └── services/
│           └── task_service.dart      Cas d'usage et règles métier
└── test/
    ├── task_test.dart                 Modèles, tri, sérialisation
    ├── task_repository_test.dart      Persistance et erreurs de stockage
    └── task_service_test.dart         Cas d'usage complets
```

Le flux d'exécution est le suivant : `TaskManagerApp` lit une commande, la traduit en appel au `TaskService`, lequel manipule des `Task` et délègue la lecture-écriture au `TaskRepository`, seule couche à toucher le système de fichiers.

## Choix techniques

**Classes abstraites et héritage.** `Task` est une classe abstraite qui porte l'état commun (identifiant, titre, priorité, échéance, état d'avancement) ainsi que les règles de validation. Elle déclare trois membres abstraits — `type`, `badge` et `urgencyScore` — que chaque sous-classe doit fournir. `SimpleTask` calcule son urgence à partir de la priorité choisie, majorée lorsque l'échéance approche ou est dépassée. `UrgentTask` fixe la priorité à `high` dès le constructeur, applique un facteur d'escalade au score et enrichit la sérialisation d'un champ supplémentaire via `super.toJson()`.

**Interfaces.** Le fichier `entity.dart` déclare trois interfaces pures avec `abstract interface class` : `Identifiable` impose un identifiant, `JsonSerializable` impose une méthode `toJson()`, et `Entity` compose les deux. `Task` implémente `Entity` ainsi que `Comparable<Task>`, ce qui permet d'appeler `list.sort()` sans fournir de comparateur.

**Généricité.** `Repository<T extends Entity>` définit le contrat de persistance indépendamment du type stocké : la borne `Entity` garantit au dépôt qu'il peut lire l'identifiant et sérialiser n'importe quelle entité. `JsonFileRepository<T>` en fournit une implémentation complète sur fichier, paramétrée par une fabrique `EntityFactory<T>` chargée de la désérialisation. `TaskRepository` n'est qu'une spécialisation de trois lignes ; ajouter une entité `Project` ne demanderait aucune réécriture du moteur de persistance.

**Exceptions personnalisées.** Toutes les erreurs prévisibles dérivent de la classe scellée `TaskManagerException` : `TaskNotFoundException`, `DuplicateTaskException`, `InvalidTaskException`, `InvalidPriorityException`, `TaskAlreadyDoneException` et `StorageException`. Chacune porte un message rédigé pour l'utilisateur final, ce qui permet à la boucle principale de les intercepter en un seul point sans masquer les véritables erreurs de programmation.

**Persistance.** Les entités sont chargées une seule fois puis conservées en mémoire ; chaque écriture réécrit le fichier complet, formaté avec indentation pour rester lisible. Un fichier absent ou vide est traité comme une collection vide, si bien que le premier lancement ne provoque aucune erreur, tandis qu'un fichier corrompu déclenche une `StorageException` explicite.

## Format des données

```json
[
  {
    "id": "m2k9xq1-0f3a",
    "type": "urgent",
    "title": "Corriger la panne serveur",
    "priority": "high",
    "deadline": "2026-08-15T08:00:00.000",
    "createdAt": "2026-08-14T09:12:44.318",
    "isDone": false,
    "escalationFactor": 2
  },
  {
    "id": "m2k9y02-1b7c",
    "type": "simple",
    "title": "Réviser les tests",
    "priority": "medium",
    "deadline": null,
    "createdAt": "2026-08-14T09:13:02.774",
    "isDone": true
  }
]
```

Le champ `type` sert de discriminant : il permet à la fabrique `Task.fromJson` de reconstruire la sous-classe exacte lors de la relecture du fichier.
