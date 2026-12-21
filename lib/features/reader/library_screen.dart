import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/widgets/cover_image.dart';
import '../../models/downloaded_work.dart';
import '../../models/work.dart';
import '../../services/download_service.dart';
import '../../services/favorites_service.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ma bibliothèque'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Téléchargées'),
              Tab(text: 'Favoris'),
              Tab(text: 'Plus tard'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _DownloadsTab(),
            _ListTab(kind: ListKind.favori),
            _ListTab(kind: ListKind.plusTard),
          ],
        ),
      ),
    );
  }
}

class _LibraryData {
  const _LibraryData({required this.items, required this.directory});

  final List<DownloadedWork> items;
  final String directory;
}

class _DownloadsTab extends StatefulWidget {
  const _DownloadsTab();

  @override
  State<_DownloadsTab> createState() => _DownloadsTabState();
}

class _DownloadsTabState extends State<_DownloadsTab> {
  late Future<_LibraryData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
    DownloadService.instance.changes.addListener(_reload);
  }

  @override
  void dispose() {
    DownloadService.instance.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _data = _load());
  }

  Future<_LibraryData> _load() async {
    final items = await DownloadService.instance.list();
    final directory = await DownloadService.instance.directoryPath();
    return _LibraryData(items: items, directory: directory);
  }

  Future<void> _remove(DownloadedWork item) async {
    final messenger = ScaffoldMessenger.of(context);
    await DownloadService.instance.remove(item.id);
    messenger.showSnackBar(
      const SnackBar(content: Text('Téléchargement supprimé.')),
    );
  }

  Widget _buildCover(DownloadedWork item, String directory) {
    final name = item.coverFileName;
    final placeholder = Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.menu_book),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 56,
        height: 80,
        child: name == null
            ? placeholder
            : Image.file(
          File('$directory/$name'),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => placeholder,
        ),
      ),
    );
  }

  Widget _buildCard(DownloadedWork item, String directory) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/lecture-locale', extra: item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _buildCover(item, directory),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.titre,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.authorName ?? 'Auteur inconnu',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(item.type.label, style: textTheme.bodySmall),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'supprimer') {
                    _remove(item);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'supprimer',
                    child: Text('Supprimer du téléphone'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_LibraryData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(
            child: Text('Impossible de charger la bibliothèque.'),
          );
        }
        final data = snapshot.data!;
        if (data.items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aucune œuvre téléchargée.\n'
                    'Téléchargez une œuvre depuis sa fiche '
                    'pour la lire sans connexion.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final item in data.items) _buildCard(item, data.directory),
          ],
        );
      },
    );
  }
}

class _ListTab extends StatefulWidget {
  const _ListTab({required this.kind});

  final ListKind kind;

  @override
  State<_ListTab> createState() => _ListTabState();
}

class _ListTabState extends State<_ListTab> {
  late Future<List<Work>> _works;

  @override
  void initState() {
    super.initState();
    _works = FavoritesService.instance.fetchList(widget.kind);
    FavoritesService.instance.changes.addListener(_reload);
  }

  @override
  void dispose() {
    FavoritesService.instance.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _works = FavoritesService.instance.fetchList(widget.kind));
  }

  Future<void> _remove(Work work) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await FavoritesService.instance.remove(work.id, widget.kind);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Action impossible. Vérifiez votre connexion.'),
        ),
      );
    }
  }

  Widget _buildCard(Work work) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/oeuvre', extra: work),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CoverImage(path: work.coverPath, width: 56, height: 80),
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
                    Text(work.type.label, style: textTheme.bodySmall),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'retirer') {
                    _remove(work);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'retirer',
                    child: Text('Retirer de la liste'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Work>>(
      future: _works,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Impossible de charger cette liste. '
                        'Vérifiez votre connexion.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          );
        }
        final works = snapshot.data ?? <Work>[];
        if (works.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                widget.kind == ListKind.favori
                    ? 'Aucun favori pour le moment.\n'
                    'Appuyez sur « Favori » sur la fiche d\'une œuvre.'
                    : 'Votre liste est vide.\n'
                    'Ajoutez des œuvres avec « À lire plus tard » '
                    'sur leur fiche.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: works.map(_buildCard).toList(),
        );
      },
    );
  }
}