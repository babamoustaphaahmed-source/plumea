import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../services/work_service.dart';

class MyWorksScreen extends StatefulWidget {
  const MyWorksScreen({super.key});

  @override
  State<MyWorksScreen> createState() => _MyWorksScreenState();
}

class _MyWorksScreenState extends State<MyWorksScreen> {
  late Future<List<Work>> _works;

  @override
  void initState() {
    super.initState();
    _works = WorkService.instance.fetchMyWorks();
  }

  Future<void> _refresh() async {
    final future = WorkService.instance.fetchMyWorks();
    setState(() => _works = future);
    try {
      await future;
    } catch (_) {
      // L'erreur est affichée par le FutureBuilder
    }
  }

  Future<void> _publish() async {
    await context.push<bool>('/publier');
    if (mounted) await _refresh();
  }

  Future<void> _confirmDelete(Work work) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette œuvre ?'),
        content: Text('« ${work.titre} » sera supprimée définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await WorkService.instance.deleteWork(work);
      messenger.showSnackBar(
        const SnackBar(content: Text('Œuvre supprimée.')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Suppression impossible. Vérifiez votre connexion.'),
        ),
      );
    }
    if (mounted) await _refresh();
  }

  Color _statusColor(ColorScheme scheme, WorkStatus status) {
    switch (status) {
      case WorkStatus.publie:
        return scheme.primaryContainer;
      case WorkStatus.enAttente:
        return scheme.tertiaryContainer;
      case WorkStatus.rejete:
        return scheme.errorContainer;
      case WorkStatus.brouillon:
        return scheme.surfaceContainerHighest;
    }
  }

  Widget _buildCover(Work work) {
    final path = work.coverPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 56,
        height: 80,
        child: path == null
            ? Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Icon(Icons.menu_book),
        )
            : Image.network(
          WorkService.instance.coverUrl(path),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }

  Widget _buildSummary(List<Work> works) {
    int count(WorkStatus status) =>
        works.where((w) => w.statut == status).length;
    final vues = works.fold<int>(0, (sum, w) => sum + w.nbVues);
    final telechargements =
    works.fold<int>(0, (sum, w) => sum + w.nbTelechargements);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('Publiées : ${count(WorkStatus.publie)}')),
                Chip(
                  label: Text('En attente : ${count(WorkStatus.enAttente)}'),
                ),
                Chip(
                  label: Text('Brouillons : ${count(WorkStatus.brouillon)}'),
                ),
                Chip(label: Text('Rejetées : ${count(WorkStatus.rejete)}')),
              ],
            ),
            const SizedBox(height: 12),
            Text('Vues : $vues  ·  Téléchargements : $telechargements'),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkCard(Work work) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final motif = work.motifRejet ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCover(work),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        work.titre,
                        style: textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${work.type.label}  ·  '
                            '${work.langue == 'en' ? 'Anglais' : 'Français'}',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(work.statut.label),
                        backgroundColor: _statusColor(scheme, work.statut),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (work.statut == WorkStatus.publie) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Vues : ${work.nbVues}  ·  '
                              'Téléchargements : ${work.nbTelechargements}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'supprimer') {
                      _confirmDelete(work);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
                  ],
                ),
              ],
            ),
            if (work.statut == WorkStatus.rejete && motif.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Motif du rejet : $motif',
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes œuvres')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _publish,
        icon: const Icon(Icons.add),
        label: const Text('Publier'),
      ),
      body: FutureBuilder<List<Work>>(
        future: _works,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de charger vos œuvres.'),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          final works = snapshot.data ?? <Work>[];
          if (works.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Vous n\'avez pas encore d\'œuvre.\n'
                      'Appuyez sur « Publier » pour commencer.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                _buildSummary(works),
                const SizedBox(height: 8),
                ...works.map(_buildWorkCard),
              ],
            ),
          );
        },
      ),
    );
  }
}