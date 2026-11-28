import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/admin_service.dart';
import '../../services/work_service.dart';

class ReviewWorkScreen extends StatefulWidget {
  const ReviewWorkScreen({super.key, required this.work});

  final Work work;

  @override
  State<ReviewWorkScreen> createState() => _ReviewWorkScreenState();
}

class _ReviewWorkScreenState extends State<ReviewWorkScreen> {
  bool _loading = false;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openPdf() async {
    final path = widget.work.pdfPath;
    if (path == null) {
      _showError('Cette œuvre n\'a pas de fichier PDF.');
      return;
    }
    try {
      final url = await AdminService.instance.pdfSignedUrl(path);
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        _showError('Impossible d\'ouvrir le PDF.');
      }
    } on StorageException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Impossible d\'ouvrir le PDF.');
    }
  }

  Future<void> _validate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Publier cette œuvre ?'),
        content: const Text(
          'Elle sera visible par tous les lecteurs de l\'application.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Publier'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _loading = true);
    try {
      await AdminService.instance.validateWork(widget.work.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Œuvre publiée.')),
      );
      router.pop(true);
    } on PostgrestException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Une erreur est survenue. Vérifiez votre connexion.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reject() async {
    final motif = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const _RejectDialog(),
    );
    if (motif == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _loading = true);
    try {
      await AdminService.instance.rejectWork(widget.work.id, motif);
      messenger.showSnackBar(
        const SnackBar(content: Text('Œuvre rejetée.')),
      );
      router.pop(true);
    } on PostgrestException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Une erreur est survenue. Vérifiez votre connexion.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final work = widget.work;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final coverPath = work.coverPath;

    return Scaffold(
      appBar: AppBar(title: const Text('Validation')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 160,
                    height: 220,
                    child: coverPath == null
                        ? Container(
                      color: scheme.surfaceContainerHighest,
                      child: const Icon(Icons.menu_book, size: 48),
                    )
                        : Image.network(
                      WorkService.instance.coverUrl(coverPath),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(work.titre, style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Par ${work.authorName ?? 'auteur inconnu'}',
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${work.type.label}  ·  '
                    '${work.langue == 'en' ? 'Anglais' : 'Français'}',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text('Résumé', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(work.resume.isEmpty ? 'Aucun résumé.' : work.resume),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _openPdf,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Ouvrir le PDF'),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loading ? null : _validate,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Valider et publier'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loading ? null : _reject,
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Rejeter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rejeter l\'œuvre'),
      content: TextField(
        controller: _controller,
        maxLines: 4,
        maxLength: 500,
        decoration: InputDecoration(
          labelText: 'Motif du rejet',
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            final motif = _controller.text.trim();
            if (motif.isEmpty) {
              setState(() => _error = 'Le motif est obligatoire');
              return;
            }
            Navigator.of(context).pop(motif);
          },
          child: const Text('Rejeter'),
        ),
      ],
    );
  }
}