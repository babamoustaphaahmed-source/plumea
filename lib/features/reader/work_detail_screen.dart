import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/widgets/cover_image.dart';
import '../../models/downloaded_work.dart';
import '../../models/work.dart';
import '../../services/download_service.dart';
import '../../services/favorites_service.dart';

class WorkDetailScreen extends StatefulWidget {
  const WorkDetailScreen({super.key, required this.work});

  final Work work;

  @override
  State<WorkDetailScreen> createState() => _WorkDetailScreenState();
}

class _WorkDetailScreenState extends State<WorkDetailScreen> {
  final Set<ListKind> _lists = <ListKind>{};
  DownloadedWork? _downloaded;
  bool _checking = true;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final item = await DownloadService.instance.find(widget.work.id);
    var lists = <ListKind>{};
    try {
      lists = await FavoritesService.instance.kindsOf(widget.work.id);
    } catch (_) {
      // Hors connexion : on affiche la fiche sans les listes
    }
    if (!mounted) return;
    setState(() {
      _downloaded = item;
      _lists
        ..clear()
        ..addAll(lists);
      _checking = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _toggle(ListKind kind) async {
    final active = _lists.contains(kind);
    try {
      if (active) {
        await FavoritesService.instance.remove(widget.work.id, kind);
      } else {
        await FavoritesService.instance.add(widget.work.id, kind);
      }
      if (!mounted) return;
      setState(() {
        if (active) {
          _lists.remove(kind);
        } else {
          _lists.add(kind);
        }
      });
    } catch (_) {
      _showMessage('Action impossible. Vérifiez votre connexion.');
    }
  }

  void _read() {
    final downloaded = _downloaded;
    if (downloaded != null) {
      context.push('/lecture-locale', extra: downloaded);
    } else {
      context.push('/lecture', extra: widget.work);
    }
  }

  Future<void> _download() async {
    setState(() => _downloading = true);
    try {
      final item = await DownloadService.instance.download(widget.work);
      if (!mounted) return;
      setState(() => _downloaded = item);
      _showMessage('Œuvre téléchargée. Retrouvez-la dans Ma bibliothèque.');
    } on StorageException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Téléchargement impossible. Vérifiez votre connexion.');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _removeDownload() async {
    await DownloadService.instance.remove(widget.work.id);
    if (!mounted) return;
    setState(() => _downloaded = null);
    _showMessage('Téléchargement supprimé.');
  }

  @override
  Widget build(BuildContext context) {
    final work = widget.work;
    final textTheme = Theme.of(context).textTheme;
    final isFavori = _lists.contains(ListKind.favori);
    final isPlusTard = _lists.contains(ListKind.plusTard);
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
                  if (_downloaded != null)
                    const Chip(
                      avatar: Icon(Icons.offline_pin, size: 18),
                      label: Text('Disponible hors ligne'),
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
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  FilterChip(
                    avatar: Icon(
                      isFavori ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                    ),
                    label: const Text('Favori'),
                    selected: isFavori,
                    showCheckmark: false,
                    onSelected:
                    _checking ? null : (_) => _toggle(ListKind.favori),
                  ),
                  FilterChip(
                    avatar: Icon(
                      isPlusTard ? Icons.bookmark : Icons.bookmark_border,
                      size: 18,
                    ),
                    label: const Text('À lire plus tard'),
                    selected: isPlusTard,
                    showCheckmark: false,
                    onSelected:
                    _checking ? null : (_) => _toggle(ListKind.plusTard),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _checking ? null : _read,
                icon: const Icon(Icons.menu_book),
                label: const Text('Lire'),
              ),
              const SizedBox(height: 12),
              if (_downloaded == null)
                OutlinedButton.icon(
                  onPressed: (_checking || _downloading) ? null : _download,
                  icon: _downloading
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.download),
                  label: Text(
                    _downloading ? 'Téléchargement…' : 'Télécharger',
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: _removeDownload,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Supprimer du téléphone'),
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