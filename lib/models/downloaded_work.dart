import 'work.dart';

class DownloadedWork {
  const DownloadedWork({
    required this.id,
    required this.titre,
    required this.type,
    required this.langue,
    required this.resume,
    required this.pdfFileName,
    required this.downloadedAt,
    this.authorName,
    this.coverFileName,
  });

  final String id;
  final String titre;
  final WorkType type;
  final String langue;
  final String resume;
  final String pdfFileName;
  final DateTime downloadedAt;
  final String? authorName;
  final String? coverFileName;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titre': titre,
      'type': type.name,
      'langue': langue,
      'resume': resume,
      'pdfFileName': pdfFileName,
      'downloadedAt': downloadedAt.toIso8601String(),
      'authorName': authorName,
      'coverFileName': coverFileName,
    };
  }

  factory DownloadedWork.fromJson(Map<String, dynamic> json) {
    return DownloadedWork(
      id: json['id'] as String,
      titre: json['titre'] as String,
      type: WorkType.values.byName(json['type'] as String),
      langue: (json['langue'] as String?) ?? 'fr',
      resume: (json['resume'] as String?) ?? '',
      pdfFileName: json['pdfFileName'] as String,
      downloadedAt: DateTime.parse(json['downloadedAt'] as String),
      authorName: json['authorName'] as String?,
      coverFileName: json['coverFileName'] as String?,
    );
  }

  Work toWork() {
    return Work(
      id: id,
      titre: titre,
      type: type,
      resume: resume,
      langue: langue,
      statut: WorkStatus.publie,
      nbVues: 0,
      nbTelechargements: 0,
      createdAt: downloadedAt,
      authorName: authorName,
    );
  }
}