import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ai_config.dart';
import '../../../core/theme/theme.dart';
import '../../../data/ai/gemini_models.dart';
import '../../../data/ai/gemini_providers.dart';
import '../../../data/database/database_seeder.dart';
import '../../../data/repositories/providers.dart';
import '../../../domain/voice/voice_providers.dart';

class AssistantSettingsScreen extends ConsumerStatefulWidget {
  const AssistantSettingsScreen({super.key});

  @override
  ConsumerState<AssistantSettingsScreen> createState() =>
      _AssistantSettingsScreenState();
}

class _AssistantSettingsScreenState
    extends ConsumerState<AssistantSettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testSuccessMessage;
  String? _testErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadKeyAndModel();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _loadKeyAndModel() async {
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

    final currentModel = ref.read(geminiModelProvider);
    setState(() {
      _modelController.text = currentModel;
    });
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

  Future<void> _saveModel(String value) async {
    await ref.read(geminiModelProvider.notifier).setModel(value);
  }

  Future<void> _handleTestConnection() async {
    final key = _apiKeyController.text.trim();
    final model = _modelController.text.trim();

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
      final ok = await client.testConnection(
        key,
        model: model.isNotEmpty ? model : AiConfig.geminiModel,
      );
      if (ok && mounted) {
        await _saveKey(key);
        await _saveModel(model);
        ref.read(aiStatusProvider.notifier).reportSuccess();
        setState(() {
          _testSuccessMessage =
              'Connection successful! Gemini ($model) is active.';
          _testErrorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        String msg = 'Connection failed: $e';
        if (e is GeminiException) {
          if (e.type == GeminiErrorType.quotaExceeded) {
            msg =
                'Quota or rate limit exceeded (HTTP 429). The app will run in offline mode.';
            ref.read(aiStatusProvider.notifier).reportError('quota or rate limit');
          } else if (e.type == GeminiErrorType.offline) {
            msg = 'Device is offline. Please check your internet connection.';
            ref.read(aiStatusProvider.notifier).reportError('offline');
          } else if (e.type == GeminiErrorType.modelNotFound) {
            msg =
                'Model "$model" not found (HTTP 404). Please change the model name to a supported model (e.g. gemini-2.5-flash).';
            ref.read(aiStatusProvider.notifier).reportError('model not found');
          } else if (e.type == GeminiErrorType.timeout) {
            msg = 'Connection timed out. Please try again.';
            ref.read(aiStatusProvider.notifier).reportError('timeout');
          } else if (e.type == GeminiErrorType.badResponse) {
            msg = 'Invalid API key or bad response from Google AI Studio ($e).';
            ref.read(aiStatusProvider.notifier).reportError('bad response');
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
    if (data != null && data.text != null && mounted) {
      final text = data.text!.trim();
      setState(() {
        _apiKeyController.text = text;
      });
      await _saveKey(text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API Key pasted and saved securely.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _handleClear() async {
    setState(() {
      _apiKeyController.clear();
      _testSuccessMessage = null;
      _testErrorMessage = null;
    });
    await _saveKey('');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API Key cleared.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final geminiEnabled = ref.watch(geminiEnabledProvider);
    final geminiNotifier = ref.read(geminiEnabledProvider.notifier);
    final assistantState = ref.watch(assistantNotifierProvider);
    final assistantNotifier = ref.read(assistantNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Assistant & AI Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Gemini AI Switch Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: colors.primary,
                title: Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: colors.primary),
                    const SizedBox(width: 8),
                    const Text(
                      'Use Gemini AI',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    'Optional hybrid assistant layer for natural voice understanding and advice. When off, app runs 100% offline.',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                    ),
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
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
                  Text(
                    'Stored securely on device with hardware encryption. Never printed in logs or sent anywhere else.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      hintText: 'AIzaSy...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              size: 20,
                            ),
                            tooltip: _obscureKey ? 'Show key' : 'Hide key',
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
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

                  // Model Name Field
                  Row(
                    children: [
                      const Icon(Icons.psychology_rounded, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'Model Name',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Default: ${AiConfig.geminiModel}. If you see a model-not-found error, change this to an active Gemini model.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _modelController,
                    decoration: InputDecoration(
                      hintText: AiConfig.geminiModel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.restart_alt_rounded, size: 20),
                        tooltip: 'Reset to default model',
                        onPressed: () {
                          _modelController.text = AiConfig.geminiModel;
                          _saveModel(AiConfig.geminiModel);
                        },
                      ),
                    ),
                    onChanged: _saveModel,
                  ),
                  const SizedBox(height: 16),

                  // Test Connection Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isTesting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const Icon(Icons.cable_rounded, size: 18),
                      label: Text(
                        _isTesting
                            ? 'Testing Connection...'
                            : 'Test Connection',
                      ),
                      onPressed: _isTesting ? null : _handleTestConnection,
                    ),
                  ),

                  // Success / Error status banners
                  if (_testSuccessMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: semantics.successContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: semantics.success),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: semantics.success,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _testSuccessMessage!,
                              style: TextStyle(
                                fontSize: 13,
                                color: semantics.onSuccessContainer,
                                fontWeight: FontWeight.bold,
                              ),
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
                        color: semantics.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: semantics.error),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: semantics.error,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _testErrorMessage!,
                              style: TextStyle(
                                fontSize: 13,
                                color: semantics.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  Text(
                    'Tip: You can obtain a free API key at aistudio.google.com with no credit card required.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.primary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 3. Behavior Settings Card (Auto-listen after questions)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: colors.primary,
                title: const Text(
                  'Auto-listen after questions',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: Text(
                  'Automatically opens microphone after the assistant asks for confirmation or clarification.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                value: assistantState.autoListenAfterQuestions,
                onChanged: (_) => assistantNotifier.toggleAutoListen(),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 4. Privacy & Offline Guarantee Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.security_rounded,
                        color: colors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Data Privacy & Local Guarantee',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• All business calculations and stock operations happen 100% offline.\n'
                    '• Only item names and shop summary numbers are shared with Gemini.\n'
                    '• Customer names, phone numbers, and debts are NEVER sent.\n'
                    '• All inventory modifications require your verbal or on-screen confirmation.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 5. Demo Data Management Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.dataset_rounded,
                        color: colors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Demo Data Management',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Reset to the original deterministic 15 products and 30-day history for judge evaluation, or reload today\'s sales.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text("Reload Today's"),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.primary,
                            side: BorderSide(color: colors.primary),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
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
                            foregroundColor: semantics.error,
                            side: BorderSide(color: semantics.error),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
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
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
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
            style: TextButton.styleFrom(foregroundColor: semantics.error),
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
        SnackBar(
          content: const Text('Demo data reset to original seed successfully.'),
          backgroundColor: colors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleReloadToday() async {
    final colors = Theme.of(context).colorScheme;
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
            style: TextButton.styleFrom(foregroundColor: colors.primary),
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
        SnackBar(
          content: const Text("Today's sales reloaded successfully."),
          backgroundColor: colors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
