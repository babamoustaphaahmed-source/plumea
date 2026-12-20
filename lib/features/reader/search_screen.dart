import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/widgets/cover_image.dart';
import '../../models/work.dart';
import '../../services/reader_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Work> _items = [];

  Timer? _debounce;
  WorkType? _type;
  String? _langue;
  WorkSort _sort = WorkSort.recent;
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
    _debounce?.cancel();
    _controller.dispose();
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

  void _scheduleSearch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _loadFirst);
  }

  Future<List<Work>> _fetch(int page) {
    return ReaderService.instance.searchWorks(
      query: _controller.text,
      type: _type,
      langue: _langue,
      sort: _sort,
      page: page,
    );
  }

  Future<void> _loadFirst() async {
    _debounce?.cancel();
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
      final works = await _fetch(0);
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
      final works = await _fetch(_page);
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

  void _selectType(WorkType? type) {
    if (_type == type) return;
    _type = type;
    _loadFirst();
  }

  void _selectLangue(String? langue) {
    if (_langue == langue) return;
    _langue = langue;
    _loadFirst();
  }

  void _selectSort(WorkSort sort) {
    if (_sort == sort) return;
    _sort = sort;
    _loadFirst();
  }

  Widget _chipRow(List<Widget> chips) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final chip in chips)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: chip,
            ),
        ],
      ),
    );
  }

  Widget _buildTypeChips() {
    return _chipRow([
      ChoiceChip(
        label: const Text('Tout'),
        selected: _type == null,
        onSelected: (_) => _selectType(null),
      ),
      for (final type in WorkType.values)
        ChoiceChip(
          label: Text(type.label),
          selected: _type == type,
          onSelected: (_) => _selectType(type),
        ),
    ]);
  }

  Widget _buildLangueChips() {
    return _chipRow([
      ChoiceChip(
        label: const Text('Toutes langues'),
        selected: _langue == null,
        onSelected: (_) => _selectLangue(null),
      ),
      ChoiceChip(
        label: const Text('Français'),
        selected: _langue == 'fr',
        onSelected: (_) => _selectLangue('fr'),
      ),
      ChoiceChip(
        label: const Text('Anglais'),
        selected: _langue == 'en',
        onSelected: (_) => _selectLangue('en'),
      ),
    ]);
  }

  Widget _buildResult(Work work) {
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
                    Text(
                      '${work.type.label}  ·  '
                          '${work.langue == 'en' ? 'Anglais' : 'Français'}',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.visibility_outlined, size: 14),
                        const SizedBox(width: 4),
                        Text('${work.nbVues}', style: textTheme.bodySmall),
                      ],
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

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Impossible de charger les résultats.'),
            TextButton(
              onPressed: _loadFirst,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Aucun résultat.', textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      itemBuilder: (context, index) => _buildResult(_items[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Recherche')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: (_) => _scheduleSearch(),
              onSubmitted: (_) => _loadFirst(),
              decoration: InputDecoration(
                hintText: 'Titre ou auteur',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: PopupMenuButton<WorkSort>(
                  icon: const Icon(Icons.sort),
                  tooltip: 'Trier',
                  onSelected: _selectSort,
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: WorkSort.recent,
                      child: Text('Plus récentes'),
                    ),
                    PopupMenuItem(
                      value: WorkSort.populaires,
                      child: Text('Plus lues'),
                    ),
                  ],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildTypeChips(),
          const SizedBox(height: 4),
          _buildLangueChips(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _sort == WorkSort.recent
                    ? 'Tri : plus récentes'
                    : 'Tri : plus lues',
                style: textTheme.bodySmall,
              ),
            ),
          ),
          Expanded(child: _buildBody()),
          if (_loadingMore) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}