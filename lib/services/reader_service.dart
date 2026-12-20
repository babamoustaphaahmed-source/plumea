import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/work.dart';

enum WorkSort { recent, populaires }

class ReaderService {
  ReaderService._();

  static final ReaderService instance = ReaderService._();

  static const int pageSize = 12;

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Work>> fetchPublishedWorks({WorkType? type, int page = 0}) async {
    var query = _client
        .from('works')
        .select('*, profiles(nom)')
        .eq('statut', 'publie');
    if (type != null) {
      query = query.eq('type', type.name);
    }
    final from = page * pageSize;
    final rows = await query
        .order('validated_at', ascending: false)
        .range(from, from + pageSize - 1);
    return rows.map((row) => Work.fromMap(row)).toList();
  }

  Future<List<Work>> searchWorks({
    String query = '',
    WorkType? type,
    String? langue,
    WorkSort sort = WorkSort.recent,
    int page = 0,
  }) async {
    // On retire les caractères qui casseraient le filtre
    final cleaned = query.replaceAll(RegExp(r'[,()%*\\]'), ' ').trim();

    var request = _client
        .from('works')
        .select('*, profiles(nom)')
        .eq('statut', 'publie');

    if (cleaned.isNotEmpty) {
      final authors = await _client
          .from('profiles')
          .select('id')
          .ilike('nom', '%$cleaned%')
          .limit(50);
      final ids = authors.map((row) => row['id'] as String).toList();
      if (ids.isEmpty) {
        request = request.ilike('titre', '%$cleaned%');
      } else {
        request = request.or(
          'titre.ilike.%$cleaned%,author_id.in.(${ids.join(',')})',
        );
      }
    }
    if (type != null) {
      request = request.eq('type', type.name);
    }
    if (langue != null) {
      request = request.eq('langue', langue);
    }

    final from = page * pageSize;
    final ordered = sort == WorkSort.populaires
        ? request.order('nb_vues', ascending: false).order('id')
        : request.order('validated_at', ascending: false).order('id');
    final rows = await ordered.range(from, from + pageSize - 1);
    return rows.map((row) => Work.fromMap(row)).toList();
  }

  Future<String> pdfSignedUrl(String path) {
    return _client.storage.from('pdfs').createSignedUrl(path, 3600);
  }

  Future<void> incrementViews(String workId) async {
    try {
      await _client.rpc('incrementer_vues', params: {'p_work_id': workId});
    } catch (_) {
      // Le compteur de vues ne doit jamais bloquer la lecture
    }
  }
}