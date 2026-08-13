// ============================================================================
// repository.dart
//
// Ce fichier contient :
//   - une classe abstraite GÉNÉRIQUE Repository<T> : elle décrit les
//     opérations qu'un "dépôt de données" doit savoir faire, quel que
//     soit le type T qu'il stocke (ici, T sera Tache).
//   - TaskRepository, qui implémente Repository<Tache> et sait en plus
//     sauvegarder/charger les tâches dans un fichier JSON sur le disque.
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'task.dart';
import 'exceptions.dart';

/// GENERICS : le <T> est un "type générique". Il permet d'écrire une seule
/// fois la forme d'un dépôt (getAll/add/delete) et de la réutiliser pour
/// n'importe quel type d'objet (Tache, Utilisateur, Produit, ...) sans
/// dupliquer le code. On dit que Repository<T> est "paramétré" par T.
abstract class Repository<T> {
  List<T> getAll();
  void add(T item);
  void delete(int id);
}

/// TaskRepository "implements Repository<Tache>" : c'est notre deuxième
/// exemple d'interface. Il s'engage à fournir getAll(), add() et delete()
/// pour des objets de type Tache.
class TaskRepository implements Repository<Tache> {
  final String filePath;
  List<Tache> tasks = [];

  TaskRepository(this.filePath);

  @override
  List<Tache> getAll() {
    return tasks;
  }

  /// Ajoute une tâche au dépôt, après une petite validation, puis
  /// sauvegarde immédiatement sur le disque.
  @override
  void add(Tache task) {
    // Validation simple : on refuse un titre vide ou uniquement composé
    // d'espaces. On lève notre exception personnalisée dans ce cas.
    if (task.titre.trim().isEmpty) {
      throw DonneesInvalidesException(
        'Le titre de la tâche ne peut pas être vide.',
      );
    }

    tasks.add(task);
    save();
  }

  /// Supprime la tâche dont l'id correspond, ou lève une exception
  /// si aucune tâche ne porte cet id.
  @override
  void delete(int id) {
    final index = tasks.indexWhere((task) => task.id == id);

    if (index == -1) {
      throw TacheNonTrouveeException('Aucune tâche trouvée avec l\'id $id.');
    }

    tasks.removeAt(index);
    save();
  }

  /// Marque une tâche comme terminée, en s'appuyant sur la méthode
  /// privée _find() ci-dessous.
  void complete(int id) {
    final task = _find(id);
    task.terminer();
    save();
  }

  /// Méthode privée (le "_" devant le nom la rend privée à ce fichier) :
  /// cherche une tâche par id et la retourne, ou lève une exception.
  Tache _find(int id) {
    final index = tasks.indexWhere((task) => task.id == id);

    if (index == -1) {
      throw TacheNonTrouveeException('Aucune tâche trouvée avec l\'id $id.');
    }

    return tasks[index];
  }

  /// Écrit la liste actuelle des tâches dans le fichier JSON.
  void save() {
    final data = tasks.map((task) => task.toJson()).toList();

    final file = File(filePath);
    // createSync(recursive: true) crée aussi les dossiers parents
    // (par exemple "data/") s'ils n'existent pas encore.
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode(data));
  }

  /// Charge les tâches depuis le fichier JSON, s'il existe.
  /// Si le fichier n'existe pas encore (premier lancement), on ne fait
  /// rien : la liste reste simplement vide.
  void load() {
    final file = File(filePath);

    if (!file.existsSync()) {
      return;
    }

    final data = jsonDecode(file.readAsStringSync());

    tasks = (data as List).map((item) {
      final map = item as Map<String, dynamic>;

      // On retrouve l'enum Priorite à partir de sa version texte ("faible",
      // "moyenne", "elevee") stockée dans le JSON. Si le texte ne
      // correspond à rien de connu, on lève notre exception personnalisée
      // plutôt que de laisser Dart planter avec une erreur générique.
      final priorite = Priorite.values.firstWhere(
        (p) => p.name == map['priorite'],
        orElse: () => throw DonneesInvalidesException(
          'Priorité inconnue dans le fichier de sauvegarde : '
          '${map['priorite']}',
        ),
      );

      final dateLimite = map['dateLimite'] == null
          ? null
          : DateTime.parse(map['dateLimite']);

      if (map['type'] == 'urgente') {
        return TacheUrgente(
          id: map['id'],
          titre: map['titre'],
          dateLimite: dateLimite,
          terminee: map['terminee'],
        );
      }

      return TacheNormale(
        id: map['id'],
        titre: map['titre'],
        priorite: priorite,
        dateLimite: dateLimite,
        terminee: map['terminee'],
      );
    }).toList();
  }

  /// Trie les tâches par priorité, de la plus élevée à la plus faible.
  /// On compare b.priorite.index à a.priorite.index (et non l'inverse)
  /// pour obtenir un ordre décroissant, puisque elevee a l'index le
  /// plus grand dans l'enum Priorite.
  void sortByPriority() {
    tasks.sort((a, b) => b.priorite.index.compareTo(a.priorite.index));
  }

  /// Trie les tâches par date limite croissante. Les tâches sans date
  /// limite sont placées à la fin de la liste.
  void sortByDate() {
    tasks.sort((a, b) {
      if (a.dateLimite == null && b.dateLimite == null) return 0;
      if (a.dateLimite == null) return 1;
      if (b.dateLimite == null) return -1;

      return a.dateLimite!.compareTo(b.dateLimite!);
    });
  }
}
