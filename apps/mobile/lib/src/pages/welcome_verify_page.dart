import 'package:flutter/material.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import '../services/auth_service.dart';

class WelcomeVerifyPage extends StatefulWidget {
  const WelcomeVerifyPage({super.key, required this.authService});

  final AuthService authService;

  @override
  State<WelcomeVerifyPage> createState() => _WelcomeVerifyPageState();
}

class _WelcomeVerifyPageState extends State<WelcomeVerifyPage> {
  final TextEditingController _emailController = TextEditingController();
  bool _loading = false;
  String? _message;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      await widget.authService.sendEmailLink(_emailController.text);
      setState(() {
        _message = 'Verification link sent. Open it on this phone.';
      });
    } catch (error) {
      setState(() {
        _message = 'Failed to send verification link: $error';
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
      appBar: AppBar(title: const Text('Uniffiti Reporter')),
      body: Center(
        child: SizedBox(
          width: 420,
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Verify your school email to register this device.'),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'School email',
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: _loading ? 'Sending...' : 'Send verification link',
                  onPressed: _loading ? null : _sendLink,
                  expanded: true,
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
