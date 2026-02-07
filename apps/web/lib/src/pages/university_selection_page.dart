import 'package:flutter/material.dart';
import 'package:uniffiti_contracts/contracts.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import '../services/university_service.dart';
import 'map_page.dart';

class UniversitySelectionPage extends StatefulWidget {
  const UniversitySelectionPage({super.key});

  @override
  State<UniversitySelectionPage> createState() => _UniversitySelectionPageState();
}

class _UniversitySelectionPageState extends State<UniversitySelectionPage> {
  final UniversityService _universityService = UniversityService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select University')),
      body: StreamBuilder(
        stream: _universityService.streamUniversities(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final universities = snapshot.data ?? const [];
          if (universities.isEmpty) {
            return const Center(child: Text('No universities configured'));
          }

          return Center(
            child: SizedBox(
              width: 520,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: universities.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final university = universities[index];
                  return AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                university.displayName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text('Map visibility: ${university.mapVisibility.wire}'),
                            ],
                          ),
                        ),
                        AppButton(
                          label: 'Open map',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MapPage(universityId: university.universityId),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
