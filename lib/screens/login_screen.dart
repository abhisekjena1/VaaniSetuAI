import 'package:flutter/material.dart';

import '../services/profile_service.dart';

class LoginScreen extends StatefulWidget {
  final Future<void> Function(MerchantProfile) onContinue;

  const LoginScreen({super.key, required this.onContinue});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController(text: 'Abhisek');
  final _business = TextEditingController(text: 'AJ Store');
  String _locale = 'en_IN';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _business.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final name = _name.text.trim();
    final business = _business.text.trim();
    if (name.isEmpty || business.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter your name and business name.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onContinue(
        MerchantProfile(name: name, businessName: business, locale: _locale),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071B2B),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 18),
                Center(
                    child: Image.asset('assets/vaanisetu_logo.png',
                        width: 116, height: 116)),
                const SizedBox(height: 10),
                const Text('VaaniSetu AI',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        fontWeight: FontWeight.w800)),
                const Text('Your voice-first business co-pilot',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFB8CBD7), fontSize: 14)),
                const SizedBox(height: 34),
                const Text('Manage your business with just your voice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 26),
                _field(_name, 'Your name', Icons.person_outline),
                const SizedBox(height: 12),
                _field(_business, 'Business name', Icons.storefront_outlined),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _locale,
                  dropdownColor: const Color(0xFF102B40),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    prefixIcon:
                        const Icon(Icons.language, color: Color(0xFF9BB2C0)),
                    labelText: 'Preferred language',
                    labelStyle: const TextStyle(color: Color(0xFF9BB2C0)),
                    filled: true,
                    fillColor: const Color(0xFF102B40),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'en_IN', child: Text('English')),
                    DropdownMenuItem(value: 'hi_IN', child: Text('हिन्दी')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _locale = value);
                  },
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _saving ? null : _continue,
                  icon: const Icon(Icons.login),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Text(
                        _saving ? 'Saving profile...' : 'Continue to demo',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00B86B),
                      foregroundColor: Colors.white),
                ),
                const SizedBox(height: 12),
                const Text('Prototype mode • Demo data stays on this device',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF8FA6B4), fontSize: 12)),
                const SizedBox(height: 26),
                const Text('BOOKKEEPING  •  GST  •  PAYMENTS  •  CREDIT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Color(0xFF6CE59F),
                        letterSpacing: 1.2,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF9BB2C0)),
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF9BB2C0)),
        filled: true,
        fillColor: const Color(0xFF102B40),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
      ),
    );
  }
}
