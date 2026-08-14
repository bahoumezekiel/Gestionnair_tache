import 'dart:convert';
import 'dart:io';

import '../exceptions/task_exceptions.dart';
import '../models/entity.dart';
import 'repository.dart';

/// Signature d'une fabrique capable de reconstruire une entité depuis du JSON.
typedef EntityFactory<T extends Entity> = T Function(Map<String, dynamic> json);

/// Implémentation générique de [Repository] persistant les données dans un
/// fichier JSON local.
///
/// Les entités sont chargées une seule fois puis conservées en mémoire ; chaque
/// écriture réécrit le fichier complet, ce qui reste largement suffisant pour
/// une application en ligne de commande.
class JsonFileRepository<T extends Entity> extends Repository<T> {
  /// Crée un dépôt écrivant dans [file] et reconstruisant les entités avec
  /// [fromJson].
  JsonFileRepository({
    required File file,
    required EntityFactory<T> fromJson,
  })  : _file = file,
        _fromJson = fromJson;

  final File _file;
  final EntityFactory<T> _fromJson;

  List<T>? _cache;

  /// Chemin du fichier de persistance utilisé par ce dépôt.
  String get path => _file.path;

  /// Vide le cache mémoire ; la prochaine lecture repartira du fichier.
  void invalidateCache() => _cache = null;

  @override
  Future<List<T>> findAll() async {
    final entities = await _load();
    return List<T>.unmodifiable(entities);
  }

  @override
  Future<T> findById(String id) async {
    final entities = await _load();
    for (final entity in entities) {
      if (entity.id == id) {
        return entity;
      }
    }
    throw TaskNotFoundException(id);
  }

  @override
  Future<T> add(T entity) async {
    final entities = await _load();
    if (entities.any((existing) => existing.id == entity.id)) {
      throw DuplicateTaskException(entity.id);
    }
    entities.add(entity);
    await _persist(entities);
    return entity;
  }

  @override
  Future<T> update(T entity) async {
    final entities = await _load();
    final index = entities.indexWhere((existing) => existing.id == entity.id);
    if (index == -1) {
      throw TaskNotFoundException(entity.id);
    }
    entities[index] = entity;
    await _persist(entities);
    return entity;
  }

  @override
  Future<void> delete(String id) async {
    final entities = await _load();
    final index = entities.indexWhere((existing) => existing.id == id);
    if (index == -1) {
      throw TaskNotFoundException(id);
    }
    entities.removeAt(index);
    await _persist(entities);
  }

  @override
  Future<int> count() async {
    final entities = await _load();
    return entities.length;
  }

  /// Charge les entités depuis le disque, ou retourne le cache déjà constitué.
  ///
  /// Un fichier absent ou vide est traité comme une collection vide : la
  /// première utilisation de l'application ne provoque donc aucune erreur.
  Future<List<T>> _load() async {
    final cached = _cache;
    if (cached != null) {
      return cached;
    }

    try {
      if (!_file.existsSync()) {
        return _cache = <T>[];
      }

      final content = await _file.readAsString();
      if (content.trim().isEmpty) {
        return _cache = <T>[];
      }

      final decoded = jsonDecode(content);
      if (decoded is! List) {
        throw StorageException(
          'Le fichier ${_file.path} doit contenir une liste JSON.',
        );
      }

      final entities = <T>[];
      for (final item in decoded) {
        if (item is! Map) {
          throw StorageException(
            'Entrée invalide dans ${_file.path} : objet JSON attendu.',
          );
        }
        entities.add(_fromJson(Map<String, dynamic>.from(item)));
      }
      return _cache = entities;
    } on TaskManagerException {
      rethrow;
    } on FormatException catch (error) {
      throw StorageException(
        'JSON invalide dans ${_file.path} : ${error.message}',
      );
    } on FileSystemException catch (error) {
      throw StorageException(
        'Lecture impossible de ${_file.path} : ${error.message}',
      );
    }
  }

  /// Réécrit intégralement le fichier avec les [entities] fournies.
  Future<void> _persist(List<T> entities) async {
    try {
      final directory = _file.parent;
      if (!directory.existsSync()) {
        await directory.create(recursive: true);
      }
      const encoder = JsonEncoder.withIndent('  ');
      final payload = entities.map((entity) => entity.toJson()).toList();
      await _file.writeAsString(encoder.convert(payload));
      _cache = entities;
    } on FileSystemException catch (error) {
      throw StorageException(
        'Écriture impossible dans ${_file.path} : ${error.message}',
      );
    }
  }
}
