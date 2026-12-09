import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import 'user.dart';
import 'users_model.dart';
import 'new_user_screen.dart';
import 'user_detail_screen.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});
  @override
  Widget build(BuildContext context) => Consumer<UsersModel>(
    builder: (context, m, child) {
      final Widget body = m.loading
          ? const LoadingView()
          : switch (m.error) {
              null => RefreshIndicator(
                onRefresh: m.load,
                child: UserList(m.items),
              ),
              NoConnectionException() => Offline(onRetry: m.load),
              NotFoundException() || UnauthorizedException() =>
                const GenericError(message: 'Request rejected or not found.'),
              ServerException(:final status) => ServerError(
                status,
                onRetry: m.load,
              ),
              BadResponseException() => const GenericError(),
            };
      return Scaffold(
        appBar: AppBar(
          title: Text('Users (${m.items.length})'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: m.loading ? null : m.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: body,
        floatingActionButton: m.loading || m.error != null
            ? null
            : FloatingActionButton.extended(
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const NewUserScreen()),
                  );
                },
                icon: const Icon(Icons.person_add),
                label: const Text('New user'),
              ),
      );
    },
  );
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Loading users…'),
      ],
    ),
  );
}

class Offline extends StatelessWidget {
  const Offline({super.key, required this.onRetry});
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.wifi_off, size: 48),
        const Text('No connection. Try again.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

class ServerError extends StatelessWidget {
  const ServerError(this.status, {super.key, required this.onRetry});
  final int status;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Server error ($status)'),
        FilledButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

class GenericError extends StatelessWidget {
  const GenericError({
    super.key,
    this.message = 'Invalid server response. Please report this issue.',
  });
  final String message;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class UserList extends StatelessWidget {
  const UserList(this.items, {super.key});
  final List<User> items;
  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.only(bottom: 90),
    itemCount: items.isEmpty ? 1 : items.length,
    separatorBuilder: (_, index) => const Divider(height: 1),
    itemBuilder: (context, index) {
      if (items.isEmpty)
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No users yet')),
        );
      final u = items[index];
      return ListTile(
        leading: CircleAvatar(child: Text(u.name.isEmpty ? '?' : u.name[0])),
        title: Text(u.name),
        subtitle: Text('${u.email}\n${u.address.city}'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => UserDetailScreen(user: u)),
          );
        },
      );
    },
  );
}
