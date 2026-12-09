import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:myapp/models/user_model.dart';
import 'package:myapp/services/account_service.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/utils/file_exporter.dart';
import 'package:myapp/l10n/l10n_ext.dart';

class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({super.key});

  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  final _service = AccountService();
  bool _busy = false;

  Future<void> _sendPasswordReset(UserModel user) async {
    final messenger = ScaffoldMessenger.of(context);
    if (user.email == null) return;
    await Provider.of<AuthService>(context, listen: false).sendPasswordResetEmail(user.email!);
    messenger.showSnackBar(SnackBar(content: Text('Password reset link sent to ${user.email}.')));
  }

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final json = await _service.exportData();
      final date = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await FileExporter.saveJson(json, 'niyan_data_export_$date.json');
      if (saved) messenger.showSnackBar(const SnackBar(content: Text('Your data was exported.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmController = TextEditingController();
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Delete account permanently?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This deletes your profile, the properties you own (with their units, tenants, rent records, '
                  'transactions, maintenance tasks and documents) and your login. Properties shared with you are kept '
                  'for their owner. This cannot be undone — export your data first if you need it.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmController,
                  decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
                  onChanged: (_) => setDialogState(() {}),
                ),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Your password'),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: confirmController.text.trim() == 'DELETE' && passwordController.text.isNotEmpty
                  ? () => Navigator.pop(ctx, true)
                  : null,
              child: const Text('Delete forever', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ),
    );
    final password = passwordController.text;
    confirmController.dispose();
    passwordController.dispose();
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _service.deleteAccount(password);
      messenger.showSnackBar(const SnackBar(content: Text('Your account has been deleted.')));
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'wrong-password' || 'invalid-credential' => 'Incorrect password. Nothing was deleted.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        _ => 'Could not verify your account: ${e.message}',
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Deletion failed: $e. Please try again or contact support.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserModel?>(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n?.accountAndData ?? 'Account & Data')),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : AbsorbPointer(
              absorbing: _busy,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: const Text('Signed in as'),
                      subtitle: Text(user.email ?? ''),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.lock_reset_rounded),
                      title: Text(context.l10n?.changePassword ?? 'Change password'),
                      subtitle: const Text('We\'ll email you a secure reset link'),
                      onTap: () => _sendPasswordReset(user),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.download_rounded),
                      title: Text(context.l10n?.exportMyData ?? 'Export my data'),
                      subtitle: const Text('Download everything as a JSON file'),
                      onTap: _export,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('DANGER ZONE',
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.redAccent, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                      title: Text(context.l10n?.deleteAccount ?? 'Delete account', style: const TextStyle(color: Colors.redAccent)),
                      subtitle: const Text('Permanently remove your account and data'),
                      onTap: _delete,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
