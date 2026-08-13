// ============================================================================
// main.dart
//
// Point d'entrée de l'application en ligne de commande (CLI).
// Ce fichier affiche un menu, lit les choix de l'utilisateur au clavier,
// et appelle les bonnes méthodes de TaskRepository.
//
// Toutes les actions qui peuvent échouer (id inconnu, titre vide, ...)
// sont entourées d'un try/catch pour afficher un message clair au lieu
// de faire planter le programme.
// ============================================================================

import 'dart:io';

import '../lib/repository.dart';
import '../lib/task.dart';
import '../lib/exceptions.dart';

void main() {
  // Le dépôt est créé une seule fois et partagé entre toutes les actions
  // du menu, pour toujours travailler sur la même liste de tâches.
  final repository = TaskRepository('data/tasks.json');

  // On essaie de charger les tâches déjà sauvegardées. Si le fichier est
  // corrompu, on avertit l'utilisateur mais on ne bloque pas le programme.
  try {
    repository.load();
  } on DonneesInvalidesException catch (e) {
    print('Attention : le fichier de sauvegarde semble invalide ($e).');
    print('L\'application démarre avec une liste vide.');
  }

  // Boucle principale : on affiche le menu tant que l'utilisateur
  // ne choisit pas de quitter (choix "5").
  while (true) {
    print('\n===== GESTION DES TACHES =====');
    print('1. Ajouter une tâche');
    print('2. Afficher les tâches');
    print('3. Terminer une tâche');
    print('4. Supprimer une tâche');
    print('5. Quitter');

    stdout.write('Votre choix : ');
    final choix = stdin.readLineSync();

    switch (choix) {
      case '1':
        ajouterTache(repository);
        break;

      case '2':
        afficherTaches(repository);
        break;

      case '3':
        terminerTache(repository);
        break;

      case '4':
        supprimerTache(repository);
        break;

      case '5':
        print('Au revoir !');
        return;

      default:
        print('Choix invalide.');
    }
  }
}

/// Demande les informations d'une nouvelle tâche et l'ajoute au dépôt.
void ajouterTache(TaskRepository repository) {
  stdout.write('Titre : ');
  final titre = stdin.readLineSync() ?? '';

  stdout.write('Priorité (faible/moyenne/elevee) : ');
  final choix = (stdin.readLineSync() ?? '').toLowerCase();

  final priorite = switch (choix) {
    'faible' => Priorite.faible,
    'moyenne' => Priorite.moyenne,
    'elevee' => Priorite.elevee,
    // Si l'utilisateur tape autre chose, on choisit "moyenne" par défaut
    // plutôt que de bloquer la saisie.
    _ => Priorite.moyenne,
  };

  stdout.write('Date limite (YYYY-MM-DD, vide si aucune) : ');
  final date = stdin.readLineSync();

  final dateLimite = (date == null || date.isEmpty)
      ? null
      : DateTime.tryParse(date);

  // Calcul du prochain id disponible : le plus grand id existant + 1,
  // ou 1 si la liste est vide.
  final id = repository.tasks.isEmpty
      ? 1
      : repository.tasks.map((t) => t.id).reduce((a, b) => a > b ? a : b) + 1;

  // Une tâche de priorité "elevee" est créée comme TacheUrgente,
  // c'est un exemple concret de polymorphisme : les deux classes
  // héritent de Tache mais se comportent légèrement différemment.
  Tache task;
  if (priorite == Priorite.elevee) {
    task = TacheUrgente(id: id, titre: titre, dateLimite: dateLimite);
  } else {
    task = TacheNormale(
      id: id,
      titre: titre,
      priorite: priorite,
      dateLimite: dateLimite,
    );
  }

  try {
    repository.add(task);
    print('Tâche ajoutée avec succès.');
  } on DonneesInvalidesException catch (e) {
    print('Impossible d\'ajouter la tâche : $e');
  }
}

/// Affiche la liste des tâches, avec un tri au choix de l'utilisateur.
void afficherTaches(TaskRepository repository) {
  if (repository.tasks.isEmpty) {
    print('Aucune tâche pour le moment.');
    return;
  }

  stdout.write('Trier par (1: priorité, 2: date, autre: aucun tri) : ');
  final choixTri = stdin.readLineSync();

  if (choixTri == '1') {
    repository.sortByPriority();
  } else if (choixTri == '2') {
    repository.sortByDate();
  }

  print('\n--- Liste des tâches ---');
  for (final task in repository.tasks) {
    // Tache.toString() a été personnalisé dans task.dart pour un
    // affichage lisible : [#id] titre — priorité — échéance — statut.
    print(task);
  }
}

/// Demande un id et marque la tâche correspondante comme terminée.
void terminerTache(TaskRepository repository) {
  final id = demanderId('Id de la tâche à terminer : ');
  if (id == null) return;

  try {
    repository.complete(id);
    print('Tâche #$id marquée comme terminée.');
  } on TacheNonTrouveeException catch (e) {
    print('Erreur : $e');
  }
}

/// Demande un id et supprime la tâche correspondante.
void supprimerTache(TaskRepository repository) {
  final id = demanderId('Id de la tâche à supprimer : ');
  if (id == null) return;

  try {
    repository.delete(id);
    print('Tâche #$id supprimée.');
  } on TacheNonTrouveeException catch (e) {
    print('Erreur : $e');
  }
}

/// Petite fonction utilitaire : lit un id au clavier et le convertit
/// en entier. Retourne null (et affiche un message) si la saisie
/// n'est pas un nombre valide, pour éviter de faire planter le programme.
int? demanderId(String message) {
  stdout.write(message);
  final saisie = stdin.readLineSync();
  final id = int.tryParse(saisie ?? '');

  if (id == null) {
    print('Id invalide : veuillez entrer un nombre entier.');
  }

  return id;
}
