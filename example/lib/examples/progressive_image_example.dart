import 'package:material_ui/material_ui.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

/// Enlarges a cached thumbnail while the full image loads.
class ProgressiveImageExample extends StatefulWidget {
  /// Creates the image example.
  const new({super.key});

  @override
  State<ProgressiveImageExample> createState() => _ProgressiveImageExampleState();
}

class _ProgressiveImageExampleState extends State<ProgressiveImageExample> {
  static const _original = AssetImage('assets/app_icon.png');
  static const _thumbnail = ResizeImage(_original, width: 32);

  bool _expanded = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox.square(
        dimension: _expanded ? 180 : 32,
        child: ProgressiveImage(ranking: [if (_expanded) _original, _thumbnail]),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => setState(() => _expanded = !_expanded),
        child: Text(_expanded ? 'Show thumbnail' : 'Enlarge image'),
      ),
    ],
  );
}
