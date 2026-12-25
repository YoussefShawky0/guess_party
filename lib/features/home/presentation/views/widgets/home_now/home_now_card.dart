import 'package:flutter/widgets.dart';

class HomeNowCard extends StatelessWidget {
  const HomeNowCard({
    super.key,
    required this.onOpenArena,
    required this.onOpenCup,
    required this.onJoined,
  });

  final VoidCallback onOpenArena;
  final ValueChanged<String> onOpenCup;
  final ValueChanged<String> onJoined;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
