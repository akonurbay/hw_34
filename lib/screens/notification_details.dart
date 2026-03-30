import 'package:flutter/material.dart';

class NotificationDetails extends StatelessWidget {
  final Map<String, dynamic> data;
  const NotificationDetails({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notification Details')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Payload:', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(data.toString()),
            ],
          ),
        ),
      ),
    );
  }
}
