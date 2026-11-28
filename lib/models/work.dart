enum WorkType {
  roman('Roman'),
  poeme('Poème'),
  fable('Fable'),
  theatre('Théâtre');

  const WorkType(this.label);

  final String label;
}

enum WorkStatus {
  brouillon('brouillon', 'Brouillon'),
  enAttente('en_attente', 'En attente'),
  publie('publie', 'Publiée'),
  rejete('rejete', 'Rejetée');

  const WorkStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static WorkStatus fromDb(String value) {
    return WorkStatus.values.firstWhere(
          (s) => s.dbValue == value,
      orElse: () => WorkStatus.brouillon,
    );
  }
}

class Work {
  const Work({
    required this.id,
    required this.titre,
    required this.type,
    required this.resume,
    required this.langue,
    required this.statut,
    required this.nbVues,
    required this.nbTelechargements,
    required this.createdAt,
    this.coverPath,
    this.pdfPath,
    this.motifRejet,
    this.authorName,
  });

  final String id;
  final String titre;
  final WorkType type;
  final String resume;
  final String langue;
  final WorkStatus statut;
  final String? coverPath;
  final String? pdfPath;
  final String? motifRejet;
  final String? authorName;
  final int nbVues;
  final int nbTelechargements;
  final DateTime createdAt;

  factory Work.fromMap(Map<String, dynamic> map) {
    final author = map['profiles'];
    return Work(
      id: map['id'] as String,
      titre: map['titre'] as String,
      type: WorkType.values.byName(map['type'] as String),
      resume: (map['resume'] as String?) ?? '',
      langue: (map['langue'] as String?) ?? 'fr',
      statut: WorkStatus.fromDb(map['statut'] as String),
      coverPath: map['cover_path'] as String?,
      pdfPath: map['pdf_path'] as String?,
      motifRejet: map['motif_rejet'] as String?,
      authorName: author is Map<String, dynamic>
          ? author['nom'] as String?
          : null,
      nbVues: (map['nb_vues'] as num?)?.toInt() ?? 0,
      nbTelechargements: (map['nb_telechargements'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}