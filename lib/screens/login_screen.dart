import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  int _tabIndex = 0;
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _pin = ['', '', '', ''];
  int _pinIndex = 0;

  void _handleLogin() => context.go('/dashboard');

  void _inputPin(String digit) {
    if (_pinIndex < 4) {
      setState(() {
        _pin[_pinIndex] = digit;
        _pinIndex++;
      });
      if (_pinIndex == 4) {
        Future.delayed(const Duration(milliseconds: 200), () {
          context.go('/dashboard');
        });
      }
    }
  }

  void _deletePin() {
    if (_pinIndex > 0) {
      setState(() {
        _pinIndex--;
        _pin[_pinIndex] = '';
      });
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFECFDF5), Color(0xFFF0FDFA)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(Icons.storefront_rounded, size: 48, color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text('Sari-Sari POS',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Sign in to continue',
                    style: TextStyle(color: AppTheme.mutedForeground)),
                const SizedBox(height: 32),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Tab bar
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            _TabButton(
                              label: 'Password',
                              isActive: _tabIndex == 0,
                              onTap: () => setState(() => _tabIndex = 0),
                            ),
                            _TabButton(
                              label: 'PIN',
                              isActive: _tabIndex == 1,
                              onTap: () => setState(() => _tabIndex = 1),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: _tabIndex == 0 ? _buildPasswordTab() : _buildPinTab(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordTab() {
    return Column(
      children: [
        TextField(
          controller: _usernameCtrl,
          decoration: const InputDecoration(
            hintText: 'Enter username',
            prefixIcon: Icon(Icons.person_outline),
            labelText: 'Username',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: 'Enter password',
            prefixIcon: Icon(Icons.lock_outline),
            labelText: 'Password',
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _handleLogin,
          child: const Text('Login'),
        ),
      ],
    );
  }

  Widget _buildPinTab() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const Text('Enter 4-Digit PIN',
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final filled = _pin[i].isNotEmpty;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.inputBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: filled ? AppTheme.primary : AppTheme.border,
                  width: 2,
                ),
              ),
              child: Center(
                child: filled
                    ? Container(
                        width: 12, height: 12,
                        decoration: const BoxDecoration(
                            color: AppTheme.primary, shape: BoxShape.circle),
                      )
                    : null,
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        const Text('Default PIN: 1234',
            style: TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
        const SizedBox(height: 24),
        _buildNumpad(),
      ],
    );
  }

  Widget _buildNumpad() {
    final keys = ['1','2','3','4','5','6','7','8','9','','0','⌫'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: keys.map((k) {
        if (k.isEmpty) return const SizedBox();
        return GestureDetector(
          onTap: () => k == '⌫' ? _deletePin() : _inputPin(k),
          child: Container(
            decoration: BoxDecoration(
              color: k == '⌫' ? const Color(0xFFFEE2E2) : AppTheme.inputBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                k,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: k == '⌫' ? Colors.red : const Color(0xFF111827),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _TabButton({required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? Colors.white : AppTheme.mutedForeground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
