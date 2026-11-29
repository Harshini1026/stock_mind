import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/assistant/nlp/multi_item_parser.dart';
import '../../../domain/voice/voice.dart';
import '../cart_notifier.dart';

class VoiceItemEntrySheet extends ConsumerStatefulWidget {
  final List<Product> products;

  const VoiceItemEntrySheet({super.key, required this.products});

  static Future<void> show(BuildContext context, List<Product> products) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VoiceItemEntrySheet(products: products),
    );
  }

  @override
  ConsumerState<VoiceItemEntrySheet> createState() => _VoiceItemEntrySheetState();
}

class _VoiceItemEntrySheetState extends ConsumerState<VoiceItemEntrySheet> {
  final TextEditingController _textController = TextEditingController();
  bool _isListening = false;
  String _partialText = '';
  List<ParsedBillItem> _parsedItems = [];
  List<String> _unresolvedFragments = [];
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    final speechService = ref.read(speechInputServiceProvider);
    final voiceLang = ref.read(assistantNotifierProvider).currentLanguage;
    final locale = voiceLang.inputLocaleId;

    setState(() {
      _isListening = true;
      _statusMessage = 'Listening... (Speak items, e.g. "2 sugar 1 oil")';
    });

    try {
      await speechService.startListening(
        localeId: locale,
        onPartial: (partial) {
          setState(() {
            _partialText = partial;
            _textController.text = partial;
          });
        },
        onFinal: (finalText) {
          setState(() {
            _isListening = false;
            _textController.text = finalText;
            _statusMessage = null;
          });
          _parseText(finalText);
        },
        onError: (err) {
          setState(() {
            _isListening = false;
            _statusMessage = 'Voice input unavailable. You can type below.';
          });
        },
      );
    } catch (e) {
      setState(() {
        _isListening = false;
        _statusMessage = 'Voice input unavailable. You can type below.';
      });
    }
  }

  Future<void> _stopListening() async {
    final speechService = ref.read(speechInputServiceProvider);
    await speechService.stop();
    setState(() {
      _isListening = false;
    });
    if (_textController.text.isNotEmpty) {
      _parseText(_textController.text);
    }
  }

  void _parseText(String text) {
    if (text.trim().isEmpty) return;
    final parser = MultiItemParser(widget.products);
    final result = parser.parse(text);

    setState(() {
      _parsedItems = List.of(result.items);
      _unresolvedFragments = List.of(result.unresolvedFragments);
      if (_parsedItems.isEmpty && _unresolvedFragments.isEmpty) {
        _statusMessage = 'No items found in spoken text. Try again or type.';
      } else {
        _statusMessage = null;
      }
    });
  }

  void _showProductPickerForFragment(int index, String fragment) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Match "$fragment" to Product',
                style: AppTextStyles.titleMedium,
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: widget.products.length,
                itemBuilder: (ctx, i) {
                  final p = widget.products[i];
                  return ListTile(
                    title: Text(p.name),
                    subtitle: Text('Stock: ${p.stock} ${p.unit} • ₹${p.sellingPrice}'),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _unresolvedFragments.removeAt(index);
                        _parsedItems.add(
                          ParsedBillItem(
                            product: p,
                            quantity: 1.0,
                            unit: p.unit,
                            confidence: 1.0,
                            rawFragment: fragment,
                          ),
                        );
                      });
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addAllToCart() {
    final semantics = context.semanticColors;
    final cartNotifier = ref.read(cartNotifierProvider.notifier);
    int addedCount = 0;
    String? stockError;

    for (final item in _parsedItems) {
      if (item.hasResolvedProduct) {
        try {
          cartNotifier.addItem(item.product!, quantity: item.quantity);
          addedCount++;
        } catch (e) {
          stockError = e.toString().replaceFirst('Bad state: ', '');
        }
      }
    }

    Navigator.pop(context);

    if (stockError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(stockError),
          backgroundColor: semantics.error,
        ),
      );
    } else if (addedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.appLanguage == AppLanguage.tamil
                ? '$addedCount பொருட்கள் பில்லில் சேர்க்கப்பட்டன!'
                : '$addedCount items added to bill!',
          ),
          backgroundColor: semantics.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outline.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.mic_rounded, color: colors.primary, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'Voice Item Entry',
                    style: AppTextStyles.titleMedium.copyWith(color: colors.onSurface),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: colors.onSurfaceVariant),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Speech or text input box
          TextField(
            controller: _textController,
            decoration: InputDecoration(
              hintText: 'Speak or type: e.g. "2 sugar, 1 oil, 3 biscuit"',
              prefixIcon: Icon(Icons.keyboard_alt_outlined, color: colors.onSurfaceVariant),
              suffixIcon: IconButton(
                icon: Icon(Icons.search_rounded, color: colors.primary),
                onPressed: () => _parseText(_textController.text),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: colors.surfaceContainer,
            ),
            onSubmitted: _parseText,
          ),
          const SizedBox(height: 12),

          // Mic button and status
          Row(
            children: [
              IconButton.filled(
                onPressed: _isListening ? _stopListening : _startListening,
                icon: Icon(
                  _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: colors.onPrimary,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: _isListening ? semantics.error : colors.primary,
                  padding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _statusMessage ??
                      (_isListening
                          ? (_partialText.isEmpty ? 'Listening...' : _partialText)
                          : 'Tap mic to speak items, or type above.'),
                  style: TextStyle(
                    fontSize: 13,
                    color: _isListening ? colors.primary : colors.onSurfaceVariant,
                    fontWeight: _isListening ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),

          // Parsed Items Chips
          if (_parsedItems.isNotEmpty || _unresolvedFragments.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Parsed Items:',
              style: AppTextStyles.bodySmall.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._parsedItems.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  return Chip(
                    avatar: Icon(
                      item.hasResolvedProduct ? Icons.check_circle_rounded : Icons.help_outline_rounded,
                      size: 16,
                      color: item.hasResolvedProduct ? semantics.success : semantics.warning,
                    ),
                    label: Text(
                      '${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unit ?? ""} ${item.product?.name ?? item.rawFragment}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    deleteIcon: Icon(Icons.close_rounded, size: 16, color: colors.onSurfaceVariant),
                    onDeleted: () {
                      setState(() {
                        _parsedItems.removeAt(idx);
                      });
                    },
                  );
                }),
                ..._unresolvedFragments.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final frag = entry.value;
                  return ActionChip(
                    avatar: Icon(Icons.warning_amber_rounded, size: 16, color: semantics.warning),
                    label: Text(
                      'Unknown: "$frag" (Pick)',
                      style: TextStyle(fontSize: 12, color: semantics.onWarningContainer),
                    ),
                    backgroundColor: semantics.warningContainer,
                    onPressed: () => _showProductPickerForFragment(idx, frag),
                  );
                }),
              ],
            ),
          ],

          const SizedBox(height: 20),

          // Add to Bill Button
          ElevatedButton.icon(
            onPressed: _parsedItems.any((i) => i.hasResolvedProduct) ? _addAllToCart : null,
            icon: const Icon(Icons.add_shopping_cart_rounded),
            label: Text(
              'Add ${_parsedItems.where((i) => i.hasResolvedProduct).length} Items to Bill',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
