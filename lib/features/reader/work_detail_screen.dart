import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/widgets/cover_image.dart';
import '../../models/work.dart';

class WorkDetailScreen extends StatelessWidget {
  const WorkDetailScreen({super.key, required this.work});

  final Work work;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Fiche de l\'œuvre')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: CoverImage(
                  path: work.coverPath,
                  width: 180,
                  height: 250,
                  borderRadius: 10,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                work.titre,
                style: textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Par ${work.authorName ?? 'auteur inconnu'}',
                style: textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  Chip(label: Text(work.type.label)),
                  Chip(
                    label: Text(work.langue == 'en' ? 'Anglais' : 'Français'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.visibility_outlined, size: 18),
                  const SizedBox(width: 4),
                  Text('${work.nbVues}'),
                  const SizedBox(width: 24),
                  const Icon(Icons.download_outlined, size: 18),
                  const SizedBox(width: 4),
                  Text('${work.nbTelechargements}'),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.push('/lecture', extra: work),
                icon: const Icon(Icons.menu_book),
                label: const Text('Lire'),
              ),
              const SizedBox(height: 24),
              Text('Résumé', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(work.resume.isEmpty ? 'Aucun résumé.' : work.resume),
            ],
          ),
        ),
      ),
    );
  }
}