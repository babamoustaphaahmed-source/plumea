import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/downloaded_work.dart';
import '../models/work.dart';
import 'auth_service.dart';

class DownloadService {
  DownloadService._();

  static final DownloadService instance = DownloadService._();

  /// Change à chaque téléchargement ou suppression, pour rafraîchir la bibliothèque.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  SupabaseClient get _client => Supabase.instance.client;

  String get _key {
    final userId = AuthService.instance.currentUser?.id ?? 'anonyme';
    return 'downloads_$userId';
  }

  Future<Directory> _directory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/downloads');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> directoryPath() async {
    final dir = await _directory();
    return dir.path;
  }

  Future<String> pdfPathOf(DownloadedWork item) async {
    final dir = await _directory();
    return '${dir.path}/${item.pdfFileName}';
  }

  Future<List<DownloadedWork>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? <String>[];
    final items = <DownloadedWork>[];
    for (final entry in raw) {
      try {
        items.add(
          DownloadedWork.fromJson(jsonDecode(entry) as Map<String, dynamic>),
        );
      } catch (_) {
        // Entrée illisible : on l'ignore
      }
    }
    items.sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    return items;
  }

  Future<DownloadedWork?> find(String workId) async {
    final items = await list();
    for (final item in items) {
      if (item.id == workId) return item;
    }
    return null;
  }

  Future<DownloadedWork> download(Work work) async {
    final pdfPath = work.pdfPath;
    if (pdfPath == null) {
      throw Exception('Cette œuvre n\'a pas de fichier PDF.');
    }
    final dir = await _directory();

    final pdfBytes = await _client.storage.from('pdfs').download(pdfPath);
    final pdfFileName = '${work.id}.pdf';
    await File('${dir.path}/$pdfFileName').writeAsBytes(pdfBytes);

    String? coverFileName;
    final coverPath = work.coverPath;
    if (coverPath != null) {
      try {
        final coverBytes =
        await _client.storage.from('covers').download(coverPath);
        final ext = coverPath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
        coverFileName = '${work.id}_cover.$ext';
        await File('${dir.path}/$coverFileName').writeAsBytes(coverBytes);
      } catch (_) {
        coverFileName = null;
      }
    }

    final item = DownloadedWork(
      id: work.id,
      titre: work.titre,
      type: work.type,
      langue: work.langue,
      resume: work.resume,
      pdfFileName: pdfFileName,
      downloadedAt: DateTime.now(),
      authorName: work.authorName,
      coverFileName: coverFileName,
    );

    final prefs = await SharedPreferences.getInstance();
    final raw = List<String>.of(prefs.getStringList(_key) ?? <String>[]);
    raw.removeWhere((entry) => _entryId(entry) == work.id);
    raw.add(jsonEncode(item.toJson()));
    await prefs.setStringList(_key, raw);
    changes.value++;

    try {
      await _client.rpc(
        'incrementer_telechargements',
        params: {'p_work_id': work.id},
      );
    } catch (_) {
      // Le compteur ne doit jamais bloquer le téléchargement
    }
    return item;
  }

  Future<void> remove(String workId) async {
    final item = await find(workId);
    if (item == null) return;

    final dir = await _directory();
    final pdf = File('${dir.path}/${item.pdfFileName}');
    if (await pdf.exists()) {
      await pdf.delete();
    }
    final coverName = item.coverFileName;
    if (coverName != null) {
      final cover = File('${dir.path}/$coverName');
      if (await cover.exists()) {
        await cover.delete();
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = List<String>.of(prefs.getStringList(_key) ?? <String>[]);
    raw.removeWhere((entry) => _entryId(entry) == workId);
    await prefs.setStringList(_key, raw);
    changes.value++;
  }

  String? _entryId(String entry) {
    try {
      return (jsonDecode(entry) as Map<String, dynamic>)['id'] as String?;
    } catch (_) {
      return null;
    }
  }
}