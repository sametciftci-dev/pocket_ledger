import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// Centres page content and caps its width, so screens stay readable on
/// tablets and in the web demo.
class PageBody extends StatelessWidget {
  const PageBody({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: Sizes.maxContentWidth),
      child: child,
    ),
  );
}
