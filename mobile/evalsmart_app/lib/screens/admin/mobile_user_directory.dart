import 'package:flutter/material.dart';
import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/mobile_portal.dart';

class AdminMobileUserDirectory extends StatefulWidget {
  const AdminMobileUserDirectory({super.key, required this.token});
  final String token;

  @override
  State<AdminMobileUserDirectory> createState() => _AdminMobileUserDirectoryState();
}

class _AdminMobileUserDirectoryState extends State<AdminMobileUserDirectory> {
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final users = await AuthService.getUsers(widget.token);
      if (mounted) setState(() => _users = users);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load users. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = _users.where((u) =>
      ['first_name', 'last_name', 'username', 'role', 'department_name']
        .map((key) => u[key]?.toString() ?? '')
        .join(' ').toLowerCase().contains(_query)).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: Column(children: [
              const MobilePortalHeader(eyebrow: 'ADMIN', title: 'Users',
                subtitle: 'View names, roles, departments and account status.'),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Search users',
                  border: OutlineInputBorder()),
              ),
            ])),
          ),
          if ((_loading && _users.isEmpty) || _error != null || users.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: Center(
              child: _loading && _users.isEmpty ? const CircularProgressIndicator()
                : _error != null
                  ? TextButton(onPressed: _load, child: Text(_error!))
                  : const Padding(padding: EdgeInsets.all(24),
                      child: Text('No matching users.')),
            ))
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList(delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final user = users[index];
                  final name = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
                  return Card(margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(name.isEmpty ? '${user['username'] ?? ''}' : name),
                      subtitle: Text([user['role'], user['department_name'],
                        user['is_active'] == true ? 'Active' : 'Inactive']
                        .where((value) => value != null && value.toString().isNotEmpty)
                        .join(' · ')),
                    ));
                },
                childCount: users.length,
              )),
            ),
        ],
      ),
    );
  }
}
