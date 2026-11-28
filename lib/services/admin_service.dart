import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/work.dart';

class AdminService {
  AdminService._();

  static final AdminService instance = AdminService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Work>> fetchPendingWorks() async {
    final rows = await _client
        .from('works')
        .select('*, profiles(nom)')
        .eq('statut', 'en_attente')
        .order('created_at', ascending: true);
    return rows.map((row) => Work.fromMap(row)).toList();
  }

  Future<String> pdfSignedUrl(String path) {
    return _client.storage.from('pdfs').createSignedUrl(path, 600);
  }

  Future<void> validateWork(String workId) async {
    await _client.rpc('valider_oeuvre', params: {'p_work_id': workId});
  }

  Future<void> rejectWork(String workId, String motif) async {
    await _client.rpc(
      'rejeter_oeuvre',
      params: {'p_work_id': workId, 'p_motif': motif},
    );
  }
}