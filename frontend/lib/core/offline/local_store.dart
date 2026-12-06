import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Petit magasin JSON sur le disque de l'application.
///
/// Volontairement minimal : la file d'attente ne contient que quelques
/// dizaines d'entrées, une base SQLite serait disproportionnée et imposerait
/// un greffon natif de plus à quelques heures du gel. L'écriture passe par un
/// fichier temporaire puis un renommage, pour qu'une coupure en cours
/// d'écriture ne laisse jamais un fichier à moitié écrit.
///
/// Le dossier est le bac à sable de l'application : il n'est lisible ni par
/// les autres applications, ni par l'utilisateur sans outil. Il n'est pas
/// chiffré pour autant — voir la note de sécurité du README.
class LocalStore {
  const LocalStore(this._directory);

  final Future<Directory> Function() _directory;

  Future<File> _file(String name) async {
    final directory = await _directory();
    final folder = Directory('${directory.path}/vigie');
    if (!folder.existsSync()) await folder.create(recursive: true);
    return File('${folder.path}/$name.json');
  }

  /// Lit une liste d'objets. Un fichier absent ou illisible renvoie une liste
  /// vide : on ne perd pas l'application pour un fichier abîmé.
  Future<List<Map<String, dynamic>>> readList(String name) async {
    try {
      final file = await _file(name);
      if (!file.existsSync()) return const [];
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! List) return const [];
      return decoded.whereType<Map<String, dynamic>>().toList();
    } on Object {
      return const [];
    }
  }

  Future<void> writeList(String name, List<Map<String, dynamic>> items) async {
    // Sur le web il n'y a pas de dossier de documents : l'écriture échoue,
    // et c'est sans gravité — la file vit alors le temps de la session.
    // Mieux vaut cela qu'une exception qui casserait l'écran d'envoi.
    try {
      final file = await _file(name);
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(jsonEncode(items), flush: true);
      await temporary.rename(file.path);
    } on Object {
      return;
    }
  }

  Future<Map<String, dynamic>?> readObject(String name) async {
    try {
      final file = await _file(name);
      if (!file.existsSync()) return null;
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map<String, dynamic> ? decoded : null;
    } on Object {
      return null;
    }
  }

  Future<void> writeObject(String name, Map<String, dynamic>? value) async {
    try {
      final file = await _file(name);
      if (value == null) {
        if (file.existsSync()) await file.delete();
        return;
      }
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(jsonEncode(value), flush: true);
      await temporary.rename(file.path);
    } on Object {
      return;
    }
  }
}

final localStoreProvider = Provider<LocalStore>(
  (ref) => LocalStore(getApplicationDocumentsDirectory),
);
