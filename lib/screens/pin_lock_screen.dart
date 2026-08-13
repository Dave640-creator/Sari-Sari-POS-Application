import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

/// Shown at app launch only if the owner has actually set a PIN in Settings.
/// Unlike the old mock login screen, this genuinely checks entries against
/// the stored PIN — wrong digits are rejected and cleared, not waved through.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final List<String> _pin = [];
  bool _checking = false;
  bool _wrong = false;

  Future<void> _inputDigit(String digit) async {
    if (_pin.length >= 4 || _checking) return;
    setState(() {
      _pin.add(digit);
      _wrong = false;
    });
    if (_pin.length == 4) {
      setState(() => _checking = true);
      final valid = await context.read<AppProvider>().verifyPin(_pin.join());
      if (!mounted) return;
      if (valid) {
        context.go('/dashboard');
      } else {
        setState(() {
          _wrong = true;
          _checking = false;
          _pin.clear();
        });
      }
    }
  }

  void _deleteDigit() {
    if (_pin.isNotEmpty && !_checking) {
      setState(() { _pin.removeLast(); _wrong = false; });
    }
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 48),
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
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 32),
                const Text('Enter Owner PIN',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _pin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTheme.inputBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _wrong
                              ? AppTheme.destructive
                              : (filled ? AppTheme.primary : AppTheme.border),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: filled
                            ? Container(
                                width: 12, height: 12,
                                decoration: BoxDecoration(
                                    color: _wrong ? AppTheme.destructive : AppTheme.primary,
                                    shape: BoxShape.circle),
                              )
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 20,
                  child: _wrong
                      ? const Text('Incorrect PIN. Try again.',
                          style: TextStyle(color: AppTheme.destructive, fontSize: 13))
                      : null,
                ),
                const SizedBox(height: 24),
                _buildNumpad(),
              ],
            ),
          ),
        ),
      ),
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
          onTap: () => k == '⌫' ? _deleteDigit() : _inputDigit(k),
          child: Container(
            decoration: BoxDecoration(
              color: k == '⌫' ? const Color(0xFFFEE2E2) : Colors.white,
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
