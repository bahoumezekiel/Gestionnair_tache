/// Gestionnaire de tâches en ligne de commande écrit en Dart pur.
///
/// Ce fichier expose l'API publique du package : importer
/// `package:gestion_taches/gestion_taches.dart` suffit à accéder aux modèles, aux
/// dépôts, au service métier et à l'interface console.
library;

export 'src/cli/console.dart';
export 'src/cli/task_manager_app.dart';
export 'src/exceptions/task_exceptions.dart';
export 'src/models/entity.dart';
export 'src/models/priority.dart';
export 'src/models/task.dart';
export 'src/repositories/json_file_repository.dart';
export 'src/repositories/repository.dart';
export 'src/repositories/task_repository.dart';
export 'src/services/task_service.dart';
