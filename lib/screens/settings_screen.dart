import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/bottom_nav.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _hasPin = false;
  String _storeName = "Aling Maria's Store";
  String _ownerName = 'Maria Santos';

  @override
  void initState() {
    super.initState();
    _refreshPinStatus();
    _loadStoreInfo();
  }

  Future<void> _loadStoreInfo() async {
    final provider = context.read<AppProvider>();
    final storeName = await provider.getSetting('store_name');
    final ownerName = await provider.getSetting('owner_name');
    if (!mounted) return;
    setState(() {
      if (storeName != null && storeName.isNotEmpty) _storeName = storeName;
      if (ownerName != null && ownerName.isNotEmpty) _ownerName = ownerName;
    });
  }

  Future<void> _refreshPinStatus() async {
    final has = await context.read<AppProvider>().hasPin();
    if (mounted) setState(() => _hasPin = has);
  }

  Future<bool> _verifyCurrentPin() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Enter Current PIN'),
        content: TextField(controller: ctrl, obscureText: true, maxLength: 4,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(counterText: '')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final valid = await context.read<AppProvider>().verifyPin(ctrl.text.trim());
              if (mounted) Navigator.pop(context, valid);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Incorrect PIN.')));
    }
    return ok ?? false;
  }

  Future<void> _showSetPinDialog() async {
    if (_hasPin && !await _verifyCurrentPin()) return;
    final ctrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(_hasPin ? 'Change Owner PIN' : 'Set Owner PIN'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Locks the app on launch and confirms sensitive actions like deleting a product. Turning it on is optional — leave it off and the app opens straight to the dashboard.',
              style: TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
          const SizedBox(height: 12),
          TextField(controller: ctrl, obscureText: true, maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'New 4-digit PIN', counterText: '')),
          TextField(controller: confirmCtrl, obscureText: true, maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Confirm PIN', counterText: '')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final pin = ctrl.text.trim();
              if (pin.length != 4 || int.tryParse(pin) == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PIN must be exactly 4 digits.')));
                return;
              }
              if (pin != confirmCtrl.text.trim()) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PINs do not match.')));
                return;
              }
              await context.read<AppProvider>().setPin(pin);
              if (mounted) Navigator.pop(context);
              await _refreshPinStatus();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Owner PIN saved.'), backgroundColor: Colors.green));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showRemovePinDialog() async {
    if (!await _verifyCurrentPin()) return;
    await context.read<AppProvider>().clearPin();
    await _refreshPinStatus();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Owner PIN removed.')));
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Help & Support'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _HelpItem(q: 'How does Utang (credit) work?',
                  a: 'Add a record from the Utang tab. Set a customer credit limit under their profile to get warned before they go over.'),
              _HelpItem(q: 'How do I sell items per piece (tingi)?',
                  a: 'Turn on "Sell by Piece" when adding/editing a product, then tap it in POS to choose whole pack or per piece.'),
              _HelpItem(q: 'How do I track supplier costs?',
                  a: 'Tap the truck icon next to any product to log a restock — this updates stock and cost automatically.'),
              _HelpItem(q: 'Where do I lock the app?',
                  a: 'Settings → Security → Owner PIN Lock. Once set, the app asks for your PIN every time it opens.'),
              _HelpItem(q: 'Is my data backed up online?',
                  a: 'No — everything is stored locally on this device. Use "Backup Data" in Settings to save a copy you can move elsewhere.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _confirmLockNow() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Lock App Now'),
        content: const Text("You'll need to enter your Owner PIN again to get back in."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/pin-lock');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.destructive),
            child: const Text('Lock Now'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(String field, String current, String settingKey, ValueChanged<String> onSaved) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Edit $field'),
        content: TextField(controller: ctrl,
            decoration: InputDecoration(hintText: 'Enter $field')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final value = ctrl.text.trim();
              if (value.isEmpty) return;
              Navigator.pop(context);
              await context.read<AppProvider>().setSetting(settingKey, value);
              onSaved(value);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$field updated!'), backgroundColor: Colors.green));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final stats = provider.dashboardStats;

        return Scaffold(
          body: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(children: [
                  // Header
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                          colors: [Color(0xFF374151), Color(0xFF1F2937)]),
                      borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28))),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Settings',
                              style: TextStyle(color: Colors.white, fontSize: 24,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white24,
                                borderRadius: BorderRadius.circular(16)),
                            child: Row(children: [
                              Container(
                                width: 56, height: 56,
                                decoration: const BoxDecoration(
                                    color: Colors.white, shape: BoxShape.circle),
                                child: const Icon(Icons.storefront_rounded,
                                    size: 28, color: Color(0xFF374151))),
                              const SizedBox(width: 14),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(_storeName,
                                    style: const TextStyle(color: Colors.white, fontSize: 16,
                                        fontWeight: FontWeight.bold)),
                                Text('Owner: $_ownerName',
                                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                const SizedBox(height: 4),
                                // Live DB stat
                                Text(
                                  '${stats['totalProducts'] ?? 0} products  •  '
                                  '${stats['utangCustomers'] ?? 0} utang customers',
                                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
                              ])),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      _Section(title: 'Store Information', items: [
                        _Item(icon: Icons.storefront_rounded, label: 'Store Name',
                            value: _storeName,
                            onTap: () => _showEditDialog('Store Name', _storeName, 'store_name',
                                (v) => setState(() => _storeName = v))),
                        _Item(icon: Icons.person_rounded, label: 'Owner Name',
                            value: _ownerName,
                            onTap: () => _showEditDialog('Owner Name', _ownerName, 'owner_name',
                                (v) => setState(() => _ownerName = v))),
                      ]),
                      _Section(title: 'Preferences', items: [
                        _Item(icon: Icons.dark_mode_rounded, label: 'Dark Mode',
                            isToggle: true, toggleValue: provider.darkMode,
                            onToggle: (v) => provider.setDarkMode(v)),
                        _Item(icon: Icons.notifications_rounded, label: 'Notifications',
                            value: 'Low-stock and overdue-utang alerts on Dashboard',
                            isToggle: true, toggleValue: provider.notificationsEnabled,
                            onToggle: (v) => provider.setNotificationsEnabled(v)),
                      ]),
                      _Section(title: 'Security', items: [
                        _Item(icon: Icons.lock_rounded, label: 'Owner PIN Lock',
                            value: _hasPin
                                ? 'Enabled — required to open the app'
                                : 'Off — tap to turn on',
                            onTap: _showSetPinDialog),
                        if (_hasPin)
                          _Item(icon: Icons.lock_open_rounded, label: 'Turn Off PIN Lock',
                              onTap: _showRemovePinDialog),
                      ]),
                      _Section(title: 'Data & Backup', items: [
                        _Item(icon: Icons.cloud_upload_rounded, label: 'Backup Data',
                            value: 'Save a copy of all your data to this device',
                            onTap: () async {
                              final path = await context.read<AppProvider>().exportBackup();
                              if (!mounted) return;
                              if (path != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Backup saved to:\n$path'),
                                        backgroundColor: Colors.green));
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Backup failed. Please try again.'),
                                        backgroundColor: AppTheme.destructive));
                              }
                            }),
                      ]),
                      _Section(title: 'Database', items: [
                        _Item(icon: Icons.storage_rounded, label: 'Database Info',
                            value: '${stats['totalProducts'] ?? 0} products, '
                                '${stats['utangCustomers'] ?? 0} customers',
                            onTap: () {}),
                        _Item(icon: Icons.bar_chart_rounded, label: 'View Analytics',
                            onTap: () => context.go('/analytics')),
                      ]),
                      _Section(title: 'Support', items: [
                        _Item(icon: Icons.help_rounded, label: 'Help & Support',
                            onTap: _showHelpDialog),
                      ]),

                      // Lock app now (only meaningful once a PIN is set)
                      if (_hasPin) ...[
                        SizedBox(
                          width: double.infinity, height: 52,
                          child: OutlinedButton.icon(
                            onPressed: _confirmLockNow,
                            icon: const Icon(Icons.lock_clock_rounded, color: AppTheme.destructive),
                            label: const Text('Lock App Now',
                                style: TextStyle(color: AppTheme.destructive)),
                            style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppTheme.destructive),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14))),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const Text('Sari-Sari POS v1.0.0',
                          style: TextStyle(color: AppTheme.mutedForeground, fontSize: 13)),
                      const Text('© 2026 All rights reserved',
                          style: TextStyle(color: AppTheme.mutedForeground, fontSize: 11)),
                      const SizedBox(height: 8),
                    ]),
                  ),
                ]),
              ),
            ),
            const BottomNav(),
          ]),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<_Item> items;
  const _Section({required this.title, required this.items});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title.toUpperCase(),
          style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 11,
              fontWeight: FontWeight.w600, letterSpacing: 0.8)),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(color: AppTheme.cardColor(context), borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadow(context)),
        child: Column(children: items.asMap().entries.map((e) {
          final item = e.value;
          final isLast = e.key == items.length - 1;
          return Column(children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppTheme.inputFill(context),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(item.icon, size: 20)),
              title: Text(item.label, style: const TextStyle(fontSize: 14)),
              subtitle: item.value != null
                  ? Text(item.value!,
                      style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 12))
                  : null,
              trailing: item.isToggle
                  ? Switch(value: item.toggleValue ?? false, onChanged: item.onToggle,
                      activeColor: AppTheme.primary)
                  : const Icon(Icons.chevron_right_rounded, color: AppTheme.mutedForeground),
              onTap: item.onTap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            if (!isLast) const Divider(height: 1, indent: 56),
          ]);
        }).toList()),
      ),
    ]));
}

class _HelpItem extends StatelessWidget {
  final String q, a;
  const _HelpItem({required this.q, required this.a});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(q, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      const SizedBox(height: 3),
      Text(a, style: const TextStyle(color: AppTheme.mutedForeground, fontSize: 12)),
    ]),
  );
}

class _Item {
  final IconData icon;
  final String label;
  final String? value;
  final bool isToggle;
  final bool? toggleValue;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onToggle;
  const _Item({required this.icon, required this.label, this.value,
      this.isToggle = false, this.toggleValue, this.onTap, this.onToggle});
}
