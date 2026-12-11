import 'package:flutter/material.dart';

/// Halaman cadangan untuk route yang tidak dikenal atau data tidak ditemukan.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, this.routeName, this.message});

  final String? routeName;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 72),
              const SizedBox(height: 12),
              Text(
                message ?? 'Route "$routeName" tidak terdaftar.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
