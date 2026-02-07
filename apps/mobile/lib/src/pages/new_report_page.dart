import 'dart:async';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uniffiti_contracts/contracts.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import '../services/auth_service.dart';
import '../services/submission_service.dart';
import 'photo_preview_page.dart';

class NewReportPage extends StatefulWidget {
  const NewReportPage({super.key, required this.authService});

  final AuthService authService;

  @override
  State<NewReportPage> createState() => _NewReportPageState();
}

class _NewReportPageState extends State<NewReportPage> {
  final SubmissionService _submissionService = SubmissionService();
  final ImagePicker _imagePicker = ImagePicker();

  StreamSubscription<Position>? _positionStream;
  Position? _position;
  int _goodFixes = 0;
  bool _timedOut = false;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  Future<void> _initLocation() async {
    final permission = await Geolocator.checkPermission();
    final granted = permission == LocationPermission.always || permission == LocationPermission.whileInUse
        ? permission
        : await Geolocator.requestPermission();

    if (granted == LocationPermission.denied || granted == LocationPermission.deniedForever) {
      setState(() {
        _timedOut = true;
      });
      return;
    }

    _timeoutTimer = Timer(
      const Duration(seconds: DomainConstants.gpsTimeoutSeconds),
      () {
        if (!mounted || _isCaptureEnabled) {
          return;
        }
        setState(() {
          _timedOut = true;
        });
      },
    );

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
      ),
    ).listen((position) {
      final accurate = position.accuracy <= DomainConstants.gpsThresholdMeters;
      setState(() {
        _position = position;
        if (accurate) {
          _goodFixes += 1;
        } else {
          _goodFixes = 0;
        }
      });
    });
  }

  bool get _isCaptureEnabled => _goodFixes >= DomainConstants.gpsStableFixMinUpdates;

  Future<void> _capture() async {
    if (!_isCaptureEnabled || _position == null) {
      return;
    }

    final image = await _imagePicker.pickImage(
      source: ImageSource.camera,
      maxHeight: 1600,
      maxWidth: 1600,
      imageQuality: 85,
    );

    if (image == null || !mounted) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoPreviewPage(
          imageFile: File(image.path),
          position: _position!,
          submissionService: _submissionService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accuracyText = _position == null ? '--' : _position!.accuracy.toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Report'),
        actions: [
          IconButton(
            onPressed: () => widget.authService.signOut(),
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('GPS accuracy must be stable at or below 3.0m before camera unlock.'),
                  const SizedBox(height: 8),
                  Text('Current accuracy: $accuracyText m'),
                  Text('Stable fix updates: $_goodFixes/${DomainConstants.gpsStableFixMinUpdates}'),
                  if (_timedOut)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Unable to reach 3m. Move outdoors or enable high accuracy, then retry.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Capture photo',
              onPressed: _isCaptureEnabled ? _capture : null,
              expanded: true,
              leading: const Icon(Icons.camera_alt),
            ),
          ],
        ),
      ),
    );
  }
}
