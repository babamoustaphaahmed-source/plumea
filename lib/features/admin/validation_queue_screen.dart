import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../services/admin_service.dart';
import '../../services/work_service.dart';

class ValidationQueueScreen extends StatefulWidget {
  const ValidationQueueScreen({super.key});

  @override
  State<ValidationQueueScreen> createState() => _ValidationQueueScreenState();
}

class _ValidationQueueScreenState extends State<ValidationQueueScreen> {
  late Future<List<Work>> _pending;

  @override
  void initState() {
    super.initState();
    _pending = AdminService.instance.fetchPendingWorks();
  }

  Future<void> _refresh() async {
    final future = AdminService.instance.fetchPendingWorks();
    setState(() => _pending = future);
    try {
      await future;
    } catch (_) {
      // L'erreur est affichée par le FutureBuilder
    }
  }

  Future<void> _open(Work work) async {
    await context.push<bool>('/admin/validation/detail', extra: work);
    if (mounted) await _refresh();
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

  Widget _buildCard(Work work) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(work),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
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
                      'Par ${work.authorName ?? 'auteur inconnu'}',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${work.type.label}  ·  '
                          '${work.langue == 'en' ? 'Anglais' : 'Français'}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Œuvres à valider')),
      body: FutureBuilder<List<Work>>(
        future: _pending,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de charger la liste.'),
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
                  'Aucune œuvre en attente de validation.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: works.map(_buildCard).toList(),
            ),
          );
        },
      ),
    );
  }
}