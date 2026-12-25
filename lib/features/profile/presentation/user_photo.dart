import 'dart:typed_data';

import 'package:athena/features/profile/application/profile_actions.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Someone's profile picture, filling its circle, or [fallback] until they
/// add one. A new picture shows up by itself wherever this is used.
class UserPhoto extends ConsumerWidget {
  const UserPhoto({required this.userId, required this.fallback, super.key});

  final String? userId;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;
    return CirclePhoto(
      photo: id == null || id.isEmpty
          ? null
          : ref.watch(avatarProvider(id)).value,
      fallback: fallback,
    );
  }
}

/// [photo] cut to a circle that fills the space, fading from the one before.
class CirclePhoto extends StatelessWidget {
  const CirclePhoto({required this.photo, required this.fallback, super.key});

  final Uint8List? photo;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    return ClipOval(
      child: AnimatedSwitcher(
        duration: Motion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
        // Its own layout lets a tall photo shrink to fit, with gaps beside it.
        layoutBuilder: (current, previous) =>
            Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: image == null
            ? KeyedSubtree(key: const ValueKey('none'), child: fallback)
            : Image.memory(
                image,
                key: ValueKey(identityHashCode(image)),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
