import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/widgets.dart';

/// Visible only when Supabase confirms the signed-in user is in the admin
/// allowlist. Ordinary customers and collectors never see this entry.
class AdminEntryButton extends ConsumerWidget {
  const AdminEntryButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(adminStatusProvider).valueOrNull == true;
    if (!isAdmin) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space16),
      child: SecondaryButton(
        label: 'Admin review',
        icon: Icons.verified_user_outlined,
        onPressed: () => context.go(AppRoutes.admin),
      ),
    );
  }
}
