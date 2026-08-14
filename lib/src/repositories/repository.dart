import '../models/entity.dart';

/// Contrat générique de persistance.
///
/// Le paramètre de type [T] est borné par [Entity] : le dépôt est donc capable
/// de lire l'identifiant et la forme JSON de n'importe quelle entité, quel que
/// soit son type concret. La même implémentation sert ainsi aux tâches comme à
/// toute autre entité future (projets, étiquettes, utilisateurs...).
abstract class Repository<T extends Entity> {
  /// Retourne toutes les entités enregistrées.
  Future<List<T>> findAll();

  /// Retourne l'entité portant l'identifiant [id].
  Future<T> findById(String id);

  /// Enregistre une nouvelle [entity] et la retourne.
  Future<T> add(T entity);

  /// Remplace l'entité existante par [entity] et la retourne.
  Future<T> update(T entity);

  /// Supprime l'entité portant l'identifiant [id].
  Future<void> delete(String id);

  /// Retourne le nombre d'entités enregistrées.
  Future<int> count();

  /// Indique si une entité porte l'identifiant [id].
  ///
  /// Implémentation par défaut fournie par la classe abstraite : les
  /// sous-classes peuvent l'optimiser mais ne sont pas obligées de la fournir.
  Future<bool> exists(String id) async {
    final entities = await findAll();
    return entities.any((entity) => entity.id == id);
  }
}
