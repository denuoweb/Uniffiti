import 'package:flutter/material.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import '../services/auth_service.dart';

class DeviceRegistrationPage extends StatefulWidget {
  const DeviceRegistrationPage({
    super.key,
    required this.authService,
    required this.onRegistered,
  });

  final AuthService authService;
  final VoidCallback onRegistered;

  @override
  State<DeviceRegistrationPage> createState() => _DeviceRegistrationPageState();
}

class _DeviceRegistrationPageState extends State<DeviceRegistrationPage> {
  bool _loading = false;
  String? _selectedUniversity;
  List<String> _universityOptions = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _register();
  }

  Future<void> _register() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final state = await widget.authService.tryRegisterCurrentDevice(
        selectedUniversityId: _selectedUniversity,
      );

      if (state.isRegistered) {
        if (mounted) {
          widget.onRegistered();
        }
        return;
      }

      setState(() {
        _universityOptions = state.availableUniversityIds;
        _selectedUniversity = state.availableUniversityIds.isNotEmpty ? state.availableUniversityIds.first : null;
      });
    } catch (error) {
      setState(() {
        _error = '$error';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Device Registration')),
      body: Center(
        child: SizedBox(
          width: 420,
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Finalizing verification and registering this installation...'),
                const SizedBox(height: 16),
                if (_loading) const LinearProgressIndicator(),
                if (_universityOptions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Select your university:'),
                  const SizedBox(height: 8),
                  AppSelect<String>(
                    value: _selectedUniversity,
                    items: _universityOptions,
                    onChanged: (value) {
                      setState(() {
                        _selectedUniversity = value;
                      });
                    },
                    labelBuilder: (item) => item,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Register device',
                    onPressed: _loading ? null : _register,
                    expanded: true,
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
