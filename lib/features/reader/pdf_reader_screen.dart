import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../models/work.dart';
import '../../services/reader_service.dart';
import '../../services/reading_progress_service.dart';

class _ReaderData {
  const _ReaderData({required this.url, required this.page});

  final String url;
  final int page;
}

class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({super.key, required this.work});

  final Work work;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  final ValueNotifier<int> _currentPage = ValueNotifier<int>(1);
  late Future<_ReaderData> _data;
  late final PdfViewerParams _params;

  @override
  void initState() {
    super.initState();
    _params = PdfViewerParams(
      onPageChanged: (page) {
        final int? pageNumber = page;
        if (pageNumber == null) return;
        _currentPage.value = pageNumber;
        ReadingProgressService.instance.savePage(widget.work.id, pageNumber);
      },
    );
    _data = _prepare();
  }

  @override
  void dispose() {
    _currentPage.dispose();
    super.dispose();
  }

  Future<_ReaderData> _prepare() async {
    final path = widget.work.pdfPath;
    if (path == null) {
      throw Exception('Cette œuvre n\'a pas de fichier PDF.');
    }
    final url = await ReaderService.instance.pdfSignedUrl(path);
    final page = await ReadingProgressService.instance.lastPage(widget.work.id);
    ReaderService.instance.incrementViews(widget.work.id);
    return _ReaderData(url: url, page: page);
  }

  void _retry() {
    setState(() => _data = _prepare());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.work.titre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: ValueListenableBuilder<int>(
                valueListenable: _currentPage,
                builder: (context, page, child) => Text('Page $page'),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<_ReaderData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Impossible d\'ouvrir cette œuvre. '
                          'Vérifiez votre connexion.',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _retry,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }
          final data = snapshot.data!;
          _currentPage.value = data.page;
          return PdfViewer.uri(
            Uri.parse(data.url),
            initialPageNumber: data.page,
            params: _params,
          );
        },
      ),
    );
  }
}