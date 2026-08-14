import 'dart:io';

import 'package:gestion_taches/gestion_taches.dart';

/// Chemin de persistance utilisé lorsque aucun argument n'est fourni.
const String defaultStoragePath = 'data/tasks.json';

/// Point d'entrée de l'application.
///
/// Usage : `dart run bin/gestion_taches.dart [--file=<chemin>]`
Future<void> main(List<String> arguments) async {
  const console = Console();

  try {
    final storagePath = _resolveStoragePath(arguments);
    final repository = TaskRepository.atPath(storagePath);
    final service = TaskService(repository);
    final app = TaskManagerApp(service, storagePath: storagePath);
    await app.run();
  } on TaskManagerException catch (error) {
    console.error(error.message);
    exitCode = 1;
  }
}

/// Extrait le chemin du fichier de données des [arguments] de la ligne de
/// commande.
///
/// Formes acceptées : `--file=chemin`, `--file chemin`, `-f chemin`.
String _resolveStoragePath(List<String> arguments) {
  for (var index = 0; index < arguments.length; index++) {
    final argument = arguments[index];
    if (argument.startsWith('--file=')) {
      return argument.substring('--file='.length);
    }
    if ((argument == '--file' || argument == '-f') &&
        index + 1 < arguments.length) {
      return arguments[index + 1];
    }
  }
  return defaultStoragePath;
}
