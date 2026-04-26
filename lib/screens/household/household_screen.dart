import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/user.dart';
import '../../providers/user_provider.dart';
import '../../services/activity_log_service.dart';
import '../../data/models/activity_log.dart';
import '../../services/permission_service.dart';
import '../../shared/widgets/avatar_chip.dart';

const _avatarColors = [
  '#E53935',
  '#8E24AA',
  '#1E88E5',
  '#00ACC1',
  '#43A047',
  '#F4511E',
  '#6D4C41',
  '#546E7A',
];

class HouseholdScreen extends ConsumerWidget {
  const HouseholdScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersProvider);
    final activeUser = ref.watch(activeUserProvider);
    final isAdmin =
        PermissionService.can(UserAction.manageMembers, activeUser);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Household Members'),
        leading: const BackButton(),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: () => _showAddMemberDialog(context, ref),
              backgroundColor: AppTheme.primary,
              child: const Icon(Icons.person_add_outlined, color: Colors.white),
            )
          : null,
      body: usersAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (users) {
          if (users.isEmpty) {
            return const Center(child: Text('No members yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final user = users[i];
              final isCurrentUser = user.id == activeUser?.id;
              return _UserTile(
                user: user,
                isCurrentUser: isCurrentUser,
                isAdmin: isAdmin,
                allAdmins: users
                    .where((u) => u.role == UserRole.admin)
                    .toList(),
                onRoleChange: isAdmin
                    ? (role) =>
                        _changeRole(context, ref, user, role, users)
                    : null,
                onDelete: isAdmin
                    ? () =>
                        _confirmDelete(context, ref, user, users, activeUser)
                    : null,
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _changeRole(
    BuildContext context,
    WidgetRef ref,
    User user,
    UserRole newRole,
    List<User> allUsers,
  ) async {
    // Guard: can't demote last admin
    if (user.role == UserRole.admin && newRole != UserRole.admin) {
      final adminCount =
          allUsers.where((u) => u.role == UserRole.admin).length;
      if (adminCount <= 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Cannot demote the last admin.')),
        );
        return;
      }
    }
    await ref.read(usersProvider.notifier).updateRole(user.id, newRole);
    await ActivityLogService().log(
      action: ActivityAction.roleChanged,
      entityType: EntityType.member,
      entityId: user.id,
      entityName: user.name,
      metadata: {'newRole': newRole.name},
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    User user,
    List<User> allUsers,
    User? activeUser,
  ) async {
    if (user.id == activeUser?.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot remove yourself.')),
      );
      return;
    }
    final adminCount =
        allUsers.where((u) => u.role == UserRole.admin).length;
    if (user.role == UserRole.admin && adminCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Cannot remove the last admin.')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Member'),
        content:
            Text('Remove "${user.name}" from the household?'),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style:
                TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => dialogContext.pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ActivityLogService().log(
        action: ActivityAction.memberRemoved,
        entityType: EntityType.member,
        entityId: user.id,
        entityName: user.name,
      );
      await ref.read(usersProvider.notifier).delete(user.id);
    }
  }

  Future<void> _showAddMemberDialog(
      BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    String selectedColor = _avatarColors[2]; // default blue
    UserRole selectedRole = UserRole.member;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Member'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration:
                      const InputDecoration(labelText: 'Name'),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Avatar Color',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _avatarColors.map((c) {
                    final sel = c == selectedColor;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => selectedColor = c),
                      child: _ColorSwatch(colorHex: c, selected: sel),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Role',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<UserRole>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  items: UserRole.values
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.name[0].toUpperCase() +
                                r.name.substring(1)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => selectedRole = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => ctx.pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                ctx.pop();
                await ref.read(usersProvider.notifier).add(
                      name: name,
                      avatarColor: selectedColor,
                      role: selectedRole,
                    );
                // Log after add so userId is available
                final users =
                    ref.read(usersProvider).valueOrNull ?? [];
                final newUser = users.where((u) => u.name == name).lastOrNull;
                if (newUser != null) {
                  await ActivityLogService().log(
                    action: ActivityAction.memberAdded,
                    entityType: EntityType.member,
                    entityId: newUser.id,
                    entityName: newUser.name,
                  );
                }
              },
              child: const Text('Add',
                  style: TextStyle(color: AppTheme.primary)),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
  }
}

class _UserTile extends StatelessWidget {
  final User user;
  final bool isCurrentUser;
  final bool isAdmin;
  final List<User> allAdmins;
  final ValueChanged<UserRole>? onRoleChange;
  final VoidCallback? onDelete;

  const _UserTile({
    required this.user,
    required this.isCurrentUser,
    required this.isAdmin,
    required this.allAdmins,
    this.onRoleChange,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          AvatarChip(
            name: user.name,
            colorHex: user.avatarColor,
            selected: isCurrentUser,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.chipBg,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Text(
                          'You',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                _RoleBadge(role: user.role),
              ],
            ),
          ),
          if (isAdmin && onRoleChange != null) ...[
            PopupMenuButton<UserRole>(
              tooltip: 'Change role',
              icon: const Icon(Icons.more_vert,
                  color: AppTheme.textSecondary),
              onSelected: onRoleChange,
              itemBuilder: (_) => UserRole.values
                  .map((r) => PopupMenuItem(
                        value: r,
                        child: Text(r.name[0].toUpperCase() +
                            r.name.substring(1)),
                      ))
                  .toList(),
            ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.person_remove_outlined,
                    color: Colors.red, size: 20),
                tooltip: 'Remove member',
                onPressed: onDelete,
              ),
          ],
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final UserRole role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (role) {
      case UserRole.admin:
        color = const Color(0xFF00B14F);
      case UserRole.member:
        color = const Color(0xFF1E88E5);
      case UserRole.viewer:
        color = Colors.grey;
    }
    final label = role.name[0].toUpperCase() + role.name.substring(1);
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final String colorHex;
  final bool selected;
  const _ColorSwatch({required this.colorHex, required this.selected});

  Color _parse(String hex) {
    try {
      return Color(
          int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: _parse(colorHex),
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: AppTheme.primary, width: 2.5)
            : null,
      ),
      child: selected
          ? const Icon(Icons.check, color: Colors.white, size: 16)
          : null,
    );
  }
}
