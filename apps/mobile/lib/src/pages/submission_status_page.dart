import 'package:flutter/material.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import '../services/submission_service.dart';

class SubmissionStatusPage extends StatelessWidget {
  const SubmissionStatusPage({
    super.key,
    required this.submissionId,
    required this.submissionService,
  });

  final String submissionId;
  final SubmissionService submissionService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submission Status')),
      body: Center(
        child: SizedBox(
          width: 420,
          child: AppCard(
            child: StreamBuilder<String>(
              stream: submissionService.watchSubmissionStatus(submissionId),
              builder: (context, snapshot) {
                final status = snapshot.data ?? 'pending_upload';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Submission ID: $submissionId'),
                    const SizedBox(height: 8),
                    Text('Current status: $status'),
                    const SizedBox(height: 16),
                    AppButton(
                      label: 'Back to reports',
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      expanded: true,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
