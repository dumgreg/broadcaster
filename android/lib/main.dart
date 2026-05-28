import 'package:flutter/material.dart';

void main() {
  runApp(const BroadcastlyApp());
}

class BroadcastlyApp extends StatelessWidget {
  const BroadcastlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Broadcastly',
      theme: ThemeData.dark(useMaterial3: true),
      home: const Scaffold(
        body: Center(
          child: Text('Broadcastly'),
        ),
      ),
    );
  }
}
