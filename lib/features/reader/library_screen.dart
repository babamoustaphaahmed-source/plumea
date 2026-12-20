import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/downloaded_work.dart';
import '../../services/download_service.dart';

class _LibraryData {
  const _LibraryData({required this.items, required this.directory});

  final List<DownloadedWork> items;
  final String directory;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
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
    return Scaffold(
      appBar: AppBar(title: const Text('Ma bibliothèque')),
      body: FutureBuilder<_LibraryData>(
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
              for (final item in data.items)
                _buildCard(item, data.directory),
            ],
          );
        },
      ),
    );
  }
}