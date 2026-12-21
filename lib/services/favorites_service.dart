import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/work.dart';
import 'auth_service.dart';

enum ListKind {
  favori('favori'),
  plusTard('plus_tard');

  const ListKind(this.dbValue);

  final String dbValue;
}

class FavoritesService {
  FavoritesService._();

  static final FavoritesService instance = FavoritesService._();

  /// Change à chaque ajout ou retrait, pour rafraîchir les listes.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  SupabaseClient get _client => Supabase.instance.client;

  Future<Set<ListKind>> kindsOf(String workId) async {
    final rows =
    await _client.from('favorites').select('kind').eq('work_id', workId);
    final kinds = <ListKind>{};
    for (final row in rows) {
      final value = row['kind'] as String;
      for (final kind in ListKind.values) {
        if (kind.dbValue == value) {
          kinds.add(kind);
        }
      }
    }
    return kinds;
  }

  Future<void> add(String workId, ListKind kind) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      throw Exception('Aucun utilisateur connecté');
    }
    try {
      await _client.from('favorites').insert({
        'user_id': user.id,
        'work_id': workId,
        'kind': kind.dbValue,
      });
    } on PostgrestException catch (e) {
      // 23505 : déjà dans la liste, rien à faire
      if (e.code != '23505') rethrow;
    }
    changes.value++;
  }

  Future<void> remove(String workId, ListKind kind) async {
    await _client
        .from('favorites')
        .delete()
        .eq('work_id', workId)
        .eq('kind', kind.dbValue);
    changes.value++;
  }

  Future<List<Work>> fetchList(ListKind kind) async {
    final rows = await _client
        .from('favorites')
        .select('created_at, works(*, profiles(nom))')
        .eq('kind', kind.dbValue)
        .order('created_at', ascending: false);
    final works = <Work>[];
    for (final row in rows) {
      final data = row['works'];
      if (data is Map<String, dynamic>) {
        works.add(Work.fromMap(data));
      }
    }
    return works;
  }
}