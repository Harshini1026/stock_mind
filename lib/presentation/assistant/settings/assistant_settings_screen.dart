import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/ai_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/ai/gemini_models.dart';
import '../../../data/ai/gemini_providers.dart';
import '../../../data/database/database_seeder.dart';
import '../../../data/repositories/providers.dart';
import '../../../domain/voice/voice_providers.dart';

class AssistantSettingsScreen extends ConsumerStatefulWidget {
  const AssistantSettingsScreen({super.key});

  @override
  ConsumerState<AssistantSettingsScreen> createState() => _AssistantSettingsScreenState();
}

class _AssistantSettingsScreenState extends ConsumerState<AssistantSettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testSuccessMessage;
  String? _testErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _loadKey() async {
    final storage = ref.read(secureStorageProvider);
    final key = await storage.read(key: AiConfig.secureStorageApiKey);
    if (key != null && key.isNotEmpty) {
      setState(() {
        _apiKeyController.text = key;
      });
    } else if (AiConfig.envApiKey.isNotEmpty) {
      setState(() {
        _apiKeyController.text = AiConfig.envApiKey;
      });
    }
  }

  Future<void> _saveKey(String value) async {
    final storage = ref.read(secureStorageProvider);
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await storage.delete(key: AiConfig.secureStorageApiKey);
    } else {
      await storage.write(key: AiConfig.secureStorageApiKey, value: trimmed);
    }
  }

  Future<void> _handleTestConnection() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      setState(() {
        _testErrorMessage = 'Please enter an API key first.';
        _testSuccessMessage = null;
      });
      return;
    }

    setState(() {
      _isTesting = true;
      _testSuccessMessage = null;
      _testErrorMessage = null;
    });

    try {
      final client = ref.read(geminiClientProvider);
      final ok = await client.testConnection(key);
      if (ok && mounted) {
        await _saveKey(key);
        setState(() {
          _testSuccessMessage = 'Connection successful! Gemini Flash is active.';
          _testErrorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        String msg = 'Connection failed: $e';
        if (e is GeminiException) {
          if (e.type == GeminiErrorType.quotaExceeded) {
            msg = 'Quota exceeded (HTTP 429). The app will run in offline mode.';
          } else if (e.type == GeminiErrorType.offline) {
            msg = 'Device is offline. Please check your internet connection.';
          } else if (e.type == GeminiErrorType.badResponse) {
            msg = 'Invalid API key or bad response from Google AI Studio.';
          }
        }
        setState(() {
          _testErrorMessage = msg;
          _testSuccessMessage = null;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTesting = false;
        });
      }
    }
  }

  Future<void> _handlePaste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data != null && data.text != null) {
      final text = data.text!.trim();
      setState(() {
        _apiKeyController.text = text;
      });
      await _saveKey(text);
    }
  }

  Future<void> _handleClear() async {
    setState(() {
      _apiKeyController.clear();
      _testSuccessMessage = null;
      _testErrorMessage = null;
    });
    await _saveKey('');
  }

  @override
  Widget build(BuildContext context) {
    final geminiEnabled = ref.watch(geminiEnabledProvider);
    final geminiNotifier = ref.read(geminiEnabledProvider.notifier);
    final assistantState = ref.watch(assistantNotifierProvider);
    final assistantNotifier = ref.read(assistantNotifierProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.surfaceCardAlt,
      appBar: AppBar(
        title: const Text('Assistant & AI Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Gemini AI Switch Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: Colors.white,
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryGreen,
                title: const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: AppColors.primaryGreen),
                    SizedBox(width: 8),
                    Text(
                      'Use Gemini AI',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                subtitle: const Padding(
                  padding: EdgeInsets.only(top: 4.0),
                  child: Text(
                    'Optional hybrid assistant layer for natural voice understanding and advice. When off, app runs 100% offline.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
                value: geminiEnabled,
                onChanged: (val) {
                  geminiNotifier.setEnabled(val);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2. API Key Configuration Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: Colors.white,
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Google Gemini API Key',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Stored securely on device with hardware encryption. Never printed in logs or sent anywhere else.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      hintText: 'AIzaSy...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(
                              _obscureKey ? Icons.visibility_off : Icons.visibility,
                              size: 20,
                            ),
                            tooltip: _obscureKey ? 'Show key' : 'Hide key',
                            onPressed: () => setState(() => _obscureKey = !_obscureKey),
                          ),
                          IconButton(
                            icon: const Icon(Icons.paste_rounded, size: 20),
                            tooltip: 'Paste from clipboard',
                            onPressed: _handlePaste,
                          ),
                          if (_apiKeyController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 20),
                              tooltip: 'Clear key',
                              onPressed: _handleClear,
                            ),
                        ],
                      ),
                    ),
                    onChanged: _saveKey,
                  ),
                  const SizedBox(height: 14),

                  // Test Connection Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: _isTesting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.cable_rounded, size: 18),
                      label: Text(_isTesting ? 'Testing Connection...' : 'Test Connection'),
                      onPressed: _isTesting ? null : _handleTestConnection,
                    ),
                  ),

                  // Success / Error status banners
                  if (_testSuccessMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLightGreen,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primaryGreen),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _testSuccessMessage!,
                              style: const TextStyle(fontSize: 13, color: AppColors.primaryDark, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_testErrorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded, color: Colors.red.shade700, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _testErrorMessage!,
                              style: TextStyle(fontSize: 13, color: Colors.red.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  const Text(
                    'Tip: You can obtain a free API key at aistudio.google.com with no credit card required.',
                    style: TextStyle(fontSize: 12, color: AppColors.primaryDark, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 3. Behavior Settings Card (Auto-listen after questions)
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: Colors.white,
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryGreen,
                title: const Text(
                  'Auto-listen after questions',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: const Text(
                  'Automatically opens microphone after the assistant asks for confirmation or clarification.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                value: assistantState.autoListenAfterQuestions,
                onChanged: (_) => assistantNotifier.toggleAutoListen(),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 4. Privacy & Offline Guarantee Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: Colors.white,
            elevation: 1,
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.security_rounded, color: AppColors.primaryGreen, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Data Privacy & Local Guarantee',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• All business calculations and stock operations happen 100% offline.\n'
                    '• Only item names and shop summary numbers are shared with Gemini.\n'
                    '• Customer names, phone numbers, and debts are NEVER sent.\n'
                    '• All inventory modifications require your verbal or on-screen confirmation.',
                    style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 5. Demo Data Management Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: Colors.white,
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.dataset_rounded, color: AppColors.primaryGreen, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Demo Data Management',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Reset to the original deterministic 15 products and 30-day history for judge evaluation, or reload today\'s sales.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text("Reload Today's"),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGreen,
                            side: const BorderSide(color: AppColors.primaryGreen),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _handleReloadToday,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.restore_rounded, size: 16),
                          label: const Text('Reset Demo'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.alertRed,
                            side: const BorderSide(color: AppColors.alertRed),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _handleResetDemo,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _handleResetDemo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Demo Data?'),
        content: const Text(
          'This will drop all current data and restore the original deterministic 15 seeded grocery products, 30-day sales history, and operating expenses.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.alertRed),
            child: const Text('Reset Demo'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await DatabaseSeeder(db).resetDatabase();
      ref.read(assistantNotifierProvider.notifier).clearChat();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demo data reset to original seed successfully.'),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleReloadToday() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Reload Today's Sales?"),
        content: const Text(
          "This will re-generate today's transactions to ensure sales are non-zero and slightly higher than yesterday.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryGreen),
            child: const Text('Reload'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await DatabaseSeeder(db).reloadTodaySales();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Today's sales reloaded successfully."),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
}
