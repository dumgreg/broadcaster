import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  final Set<String> filteredPackages;
  final Function(String) onAddFilter;
  final Function(String) onRemoveFilter;

  const SettingsScreen({
    super.key,
    required this.filteredPackages,
    required this.onAddFilter,
    required this.onRemoveFilter,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _packageController = TextEditingController();

  @override
  void dispose() {
    _packageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('App Filters', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text('Only mirror notifications from these apps.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _packageController,
                          decoration: const InputDecoration(
                            labelText: 'Package name',
                            hintText: 'com.example.app',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          if (_packageController.text.isNotEmpty) {
                            widget.onAddFilter(_packageController.text);
                            _packageController.clear();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (widget.filteredPackages.isEmpty)
                    const Text('No filters (all apps mirrored)', style: TextStyle(color: Colors.grey))
                  else
                    Wrap(
                      spacing: 8,
                      children: widget.filteredPackages
                          .map((package) => Chip(
                                label: Text(package),
                                onDeleted: () => widget.onRemoveFilter(package),
                              ))
                          .toList(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                    'Broadcastly v1.0.0\nMirrors Android notifications to macOS using LocalSend protocol.\n\nNotifications stay on your local network.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
