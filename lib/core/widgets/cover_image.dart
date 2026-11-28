import 'package:material_ui/material_ui.dart';
import '../../services/work_service.dart';

class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.borderRadius = 6,
  });

  final String? path;
  final double? width;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final coverPath = path;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: coverPath == null
            ? Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Icon(Icons.menu_book, size: 40),
        )
            : Image.network(
          WorkService.instance.coverUrl(coverPath),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Icon(Icons.broken_image_outlined, size: 40),
          ),
        ),
      ),
    );
  }
}