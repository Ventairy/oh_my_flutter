part of '../onboarding_blur_scene.dart';

class _LocationRow extends StatelessWidget {
  const new({required this.title, required this.subtitle, this.selected = false});

  final String title;
  final String subtitle;
  final bool selected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFF437148), shape: BoxShape.circle),
        child: SizedBox.square(
          dimension: 42,
          child: Icon(
            selected
                ? const IconData(0xe0c8, fontFamily: 'MaterialIcons')
                : const IconData(0xe1b3, fontFamily: 'MaterialIcons'),
            size: 22,
            color: const Color(0xFFFFFFFF),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, color: Color(0xFF19201A)),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0xFF606761)),
            ),
          ],
        ),
      ),
      if (selected) const Icon(IconData(0xe3c9, fontFamily: 'MaterialIcons'), size: 18, color: Color(0xFF19201A)),
    ],
  );
}
