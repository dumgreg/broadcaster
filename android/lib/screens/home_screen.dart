import 'package:flutter/material.dart';
import '../services/localsend_service.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final bool isEnabled;
  final bool isListening;
  final List<LocalSendDevice> devices;
  final Set<String> filteredPackages;
  final Function(bool) onToggleEnabled;
  final VoidCallback onRefreshDevices;
  final Function(String) onAddFilter;
  final Function(String) onRemoveFilter;

  const HomeScreen({
    super.key,
    required this.isEnabled,
    required this.isListening,
    required this.devices,
    required this.filteredPackages,
    required this.onToggleEnabled,
    required this.onRefreshDevices,
    required this.onAddFilter,
    required this.onRemoveFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Broadcastly'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(
                    filteredPackages: filteredPackages,
                    onAddFilter: onAddFilter,
                    onRemoveFilter: onRemoveFilter,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isListening ? Icons.check_circle : Icons.error,
                        color: isListening ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isListening ? 'Notification Access Granted' : 'Notification Access Required',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  if (!isListening) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Please enable notification access in Settings.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: const Text('Enable Notification Mirroring'),
              subtitle: Text(isEnabled ? 'Mirroring is active' : 'Mirroring is paused'),
              value: isEnabled,
              onChanged: onToggleEnabled,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Discovered Devices', style: Theme.of(context).textTheme.titleMedium),
                      IconButton(icon: const Icon(Icons.refresh), onPressed: onRefreshDevices),
                    ],
                  ),
                  if (devices.isEmpty)
                    const Text('No devices found. Make sure the macOS app is running.', style: TextStyle(color: Colors.grey))
                  else
                    ...devices.map((device) => ListTile(
                      leading: const Icon(Icons.computer),
                      title: Text(device.alias),
                      subtitle: Text('${device.ip}:${device.port}'),
                    )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
