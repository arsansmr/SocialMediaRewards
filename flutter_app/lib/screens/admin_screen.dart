import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_strings.dart';
import '../providers/app_provider.dart';
import '../models/history_entry.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _pointsController = TextEditingController(text: '100');
  final _targetUserIdController = TextEditingController();
  String _status = '';

  @override
  void dispose() {
    _pointsController.dispose();
    _targetUserIdController.dispose();
    super.dispose();
  }

  Future<void> _confirmAndResetHistory(AppProvider app) async {
    final shouldReset = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Reset history'),
            content: const Text(
                'Are you sure you want to clear the selected user history?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Clear'),
              ),
            ],
          ),
        ) ??
        false;

    if (shouldReset) {
      setState(() => _status = 'Resetting history...');
      await app.adminResetTargetUserHistory();
      setState(() => _status = 'History cleared.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final currentUser = app.user;
    final targetUser = app.adminTargetUser;
    final logs = targetUser != null ? app.adminTargetHistory : app.history;
    final targetLabel = targetUser != null
        ? 'Target user: ${targetUser.referralCode} (${app.adminTargetUserId})'
        : 'No target user loaded';

    if (!app.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.adminTitle)),
        body: const Center(child: Text(AppStrings.adminUnauthorized)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.adminDashboardTitle)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.adminSignedInLabel.replaceFirst('%s', currentUser?.name ?? 'Unknown')),
            const SizedBox(height: 16),
            TextField(
              controller: _targetUserIdController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: AppStrings.adminLoadTargetUserLabel,
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () async {
                final targetId = int.tryParse(_targetUserIdController.text);
                if (targetId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text(AppStrings.adminInvalidUserId)),
                  );
                  return;
                }
                setState(() => _status = 'Loading user...');
                await app.adminLoadTargetUser(targetId);
                setState(() =>
                    _status = app.errorMessage ?? 'Loaded user $targetId.');
              },
              child: const Text(AppStrings.adminLoadTargetUserButton),
            ),
            const SizedBox(height: 16),
            Text(targetLabel,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            if (targetUser != null) ...[
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current balance: ${targetUser.balance} pts',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('Referral code: ${targetUser.referralCode}'),
                      const SizedBox(height: 4),
                      Text('Referrals: ${targetUser.referrals}'),
                      const SizedBox(height: 4),
                      Text('Active tasks: ${targetUser.activeTasks}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _pointsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Points to add'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: () async {
                  final val = int.tryParse(_pointsController.text) ?? 0;
                  setState(() => _status = 'Applying points...');
                  await app.adminAddPointsToTargetUser(val,
                      reason: 'Admin granted');
                  setState(() => _status = 'Added $val points to target user.');
                },
                child: const Text(AppStrings.adminAddPointsButton),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: () => _confirmAndResetHistory(app),
                child: const Text(AppStrings.adminResetHistoryButton),
              ),
              const SizedBox(height: 16),
            ],
            Text(AppStrings.adminStatusFormat.replaceFirst('%s', _status)),
            const SizedBox(height: 18),
            const Text('Recent Logs',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: logs.isEmpty
                  ? const Center(child: Text('No logs available.'))
                  : ListView.builder(
                      itemCount: logs.length,
                      itemBuilder: (context, index) {
                        final HistoryEntry e = logs[index];
                        return ListTile(
                          title: Text('${e.amount} pts — ${e.reason}'),
                          subtitle: Text(
                              '${e.timestamp}${e.platform != null ? ' • ${e.platform}' : ''}'),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
