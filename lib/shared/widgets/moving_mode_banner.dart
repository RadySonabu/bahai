import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/moving_provider.dart';

class MovingModeBanner extends ConsumerWidget {
  const MovingModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(movingSessionProvider).valueOrNull;
    if (session == null) return const SizedBox.shrink();
    return MaterialBanner(
      backgroundColor: Colors.amber[100],
      content: Text(
        'Moving Mode Active — ${session.name}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      leading: const Icon(Icons.move_to_inbox, color: Colors.amber),
      actions: [
        TextButton(
          onPressed: () => context.go('/utilities/moving'),
          child: const Text('VIEW'),
        ),
      ],
    );
  }
}
