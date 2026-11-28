import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/widgets/cover_image.dart';
import '../../models/work.dart';
import '../../services/reader_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<Work> _items = [];

  WorkType? _type;
  int _page = 0;
  int _requestId = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  Future<void> _loadFirst() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = false;
      _hasMore = true;
      _page = 0;
      _items.clear();
    });
    try {
      final works = await ReaderService.instance.fetchPublishedWorks(
        type: _type,
        page: 0,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _items.addAll(works);
        _hasMore = works.length == ReaderService.pageSize;
        _page = 1;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final requestId = _requestId;
    setState(() => _loadingMore = true);
    try {
      final works = await ReaderService.instance.fetchPublishedWorks(
        type: _type,
        page: _page,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _items.addAll(works);
        _hasMore = works.length == ReaderService.pageSize;
        _page++;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _loadingMore = false);
    }
  }

  Future<void> _refresh() async {
    final requestId = ++_requestId;
    try {
      final works = await ReaderService.instance.fetchPublishedWorks(
        type: _type,
        page: 0,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _items
          ..clear()
          ..addAll(works);
        _hasMore = works.length == ReaderService.pageSize;
        _page = 1;
        _error = false;
        _loadingMore = false;
      });
    } catch (_) {
      // On garde la liste actuelle si l'actualisation échoue
    }
  }

  void _selectType(WorkType? type) {
    if (_type == type) return;
    _type = type;
    _loadFirst();
  }

  Widget _buildCategories() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Tout'),
              selected: _type == null,
              onSelected: (_) => _selectType(null),
            ),
          ),
          for (final type in WorkType.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(type.label),
                selected: _type == type,
                onSelected: (_) => _selectType(type),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard(Work work) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => context.push('/oeuvre', extra: work),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: CoverImage(
              path: work.coverPath,
              width: double.infinity,
              height: double.infinity,
              borderRadius: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            work.titre,
            style: textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            work.authorName ?? 'Auteur inconnu',
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(String message, {bool retry = false}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(message, textAlign: TextAlign.center),
                if (retry)
                  TextButton(
                    onPressed: _loadFirst,
                    child: const Text('Réessayer'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error) {
      return _buildMessage('Impossible de charger les œuvres.', retry: true);
    }
    if (_items.isEmpty) {
      return _buildMessage('Aucune œuvre publiée pour le moment.');
    }
    return GridView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.58,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _items.length,
      itemBuilder: (context, index) => _buildCard(_items[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plumea')),
      body: Column(
        children: [
          const SizedBox(height: 8),
          _buildCategories(),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: _buildBody(),
            ),
          ),
          if (_loadingMore) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}