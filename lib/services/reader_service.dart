import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/work.dart';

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