// ============================================================================
// task.dart
//
// Ce fichier contient tout ce qui concerne le "modèle" d'une tâche :
//   - une interface (TacheInterface)
//   - une énumération (Priorite)
//   - une classe abstraite (Tache) qui implémente l'interface
//   - deux classes concrètes qui héritent de Tache (TacheNormale, TacheUrgente)
// ============================================================================

/// INTERFACE : en Dart, il n'y a pas de mot-clé "interface" séparé.
/// N'importe quelle classe peut servir d'interface : il suffit qu'une
/// autre classe l'implémente avec le mot-clé "implements".
/// Ici, TacheInterface impose que toute classe qui l'implémente
/// doit obligatoirement fournir une méthode toJson().
abstract class TacheInterface {
  Map<String, dynamic> toJson();
}

/// Énumération des niveaux de priorité possibles pour une tâche.
/// L'ordre déclaré ici (faible, moyenne, elevee) sert aussi à trier
/// les tâches par priorité grâce à la propriété `.index`.
enum Priorite { faible, moyenne, elevee }

/// CLASSE ABSTRAITE : on ne pourra jamais écrire `Tache(...)` directement,
/// il faudra passer par une sous-classe concrète (TacheNormale, TacheUrgente).
/// C'est utile ici car "une tâche" en général n'a pas vraiment de sens :
/// une tâche est toujours soit normale, soit urgente.
///
/// `implements TacheInterface` : Tache s'engage à fournir toJson().
abstract class Tache implements TacheInterface {
  int id;
  String titre;
  Priorite priorite;
  DateTime? dateLimite; // Le "?" signifie que la date est optionnelle (peut être null).
  bool terminee;

  Tache({
    required this.id,
    required this.titre,
    required this.priorite,
    this.dateLimite,
    this.terminee = false,
  });

  /// Marque la tâche comme terminée.
  void terminer() {
    terminee = true;
  }

  /// Getter abstrait : chaque sous-classe doit dire quel est son "type"
  /// (utile pour la sauvegarde en JSON et pour la relecture du fichier).
  String get type;

  /// Convertit la tâche en une Map, elle-même facilement transformable
  /// en JSON grâce à jsonEncode() (voir repository.dart).
  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titre': titre,
      'priorite': priorite.name,
      'dateLimite': dateLimite?.toIso8601String(),
      'terminee': terminee,
      'type': type,
    };
  }

  @override
  String toString() {
    final statut = terminee ? 'terminée' : 'en cours';
    final date = dateLimite == null
        ? 'sans échéance'
        : 'échéance ${dateLimite!.toIso8601String().split('T').first}';
    return '[#$id] $titre — priorité: ${priorite.name} — $date — $statut';
  }
}

/// HÉRITAGE : TacheNormale "extends" Tache, donc elle hérite de tous
/// ses champs (id, titre, priorite, ...) et de ses méthodes (terminer()).
/// Elle doit seulement fournir ce qui manquait : le getter `type`.
class TacheNormale extends Tache {
  TacheNormale({
    required super.id,
    required super.titre,
    required super.priorite,
    super.dateLimite,
    super.terminee,
  });

  @override
  String get type => 'normale';
}

/// TacheUrgente est un deuxième exemple d'héritage : Tache → TacheUrgente.
/// Particularité : une tâche urgente a TOUJOURS la priorité "elevee",
/// on n'a donc pas besoin de la demander au moment de la création.
class TacheUrgente extends Tache {
  TacheUrgente({
    required super.id,
    required super.titre,
    super.dateLimite,
    super.terminee,
  }) : super(priorite: Priorite.elevee);

  @override
  String get type => 'urgente';
}
