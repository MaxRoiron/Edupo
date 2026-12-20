import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'sign_in_prompt.dart';
import '../models/user.dart';
import '../widgets/civic_components.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<User> _users = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  bool _hasMore = false;
  Future<void> _fetchUsers({bool more = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await ApiService.getAllUsers(
      offset: more ? _users.length : 0,
    );
    if (!mounted) return;
    if (handlePrivateAccess(context, response)) return;
    if (response.success && response.data != null) {
      final list = response.data!['list'] as List<dynamic>;
      setState(() {
        final page = list.map((u) => User.fromJson(u)).toList();
        _hasMore = page.length == ApiService.pageSize;
        _users = more ? [..._users, ...page] : page;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = response.message ?? 'Erreur inconnue';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Utilisateurs'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchUsers),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: CivicNotice(
                  message: _errorMessage!,
                  error: true,
                  action: 'Réessayer',
                  onAction: _fetchUsers,
                ),
              ),
            )
          : _users.isEmpty
          ? const Center(child: Text('Aucun utilisateur trouvé.'))
          : ListView.builder(
              itemCount: _users.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _users.length) {
                  return TextButton(
                    onPressed: () => _fetchUsers(more: true),
                    child: const Text('Afficher la suite'),
                  );
                }
                final user = _users[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      child: Text(
                        user.username.isNotEmpty
                            ? user.username[0].toUpperCase()
                            : '?',
                      ),
                    ),
                    title: Text(user.username),
                    subtitle: Text(user.email),
                    trailing: user.role == 'admin'
                        ? const Chip(
                            label: Text('Admin'),
                            backgroundColor: Colors.redAccent,
                          )
                        : const Chip(label: Text('User')),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfoRow('ID', user.id.toString()),
                            const SizedBox(height: 8),
                            _buildInfoRow('Username', user.username),
                            const SizedBox(height: 8),
                            _buildInfoRow('Email', user.email),
                            const SizedBox(height: 8),
                            _buildInfoRow('Rôle', user.role),
                            const SizedBox(height: 8),
                            _buildInfoRow('Création', user.createdAt),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label : ', style: const TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value)),
      ],
    );
  }
}
