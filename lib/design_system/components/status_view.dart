import 'package:flutter/material.dart';

/// Accessible, scroll-safe presentation of a short status message.
class StatusView extends StatelessWidget {
  const StatusView({
    required this.message,
    this.loading = false,
    super.key,
  });

  final String message;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading) ...[
                const ExcludeSemantics(child: CircularProgressIndicator()),
                const SizedBox(height: 16),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
