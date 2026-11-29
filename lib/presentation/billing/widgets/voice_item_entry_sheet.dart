import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_display_formatters.dart';
import '../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/assistant/nlp/multi_item_parser.dart';
import '../../../domain/voice/voice.dart';
import '../../common/common.dart';
import '../cart_notifier.dart';

/// Redesigned Voice Item Entry Sheet (Section 4):
/// - Rounded modal sheet (radius 28)
/// - Pulsing gradient circular mic orb with state text (Listening, Thinking)
/// - Large live transcript preview
/// - Text field fallback with send button
/// - Parsed items as editable rounded cards (product, quantity stepper, remove)
/// - Unresolved fragments as outlined chips with "Pick product" action
/// - Full-width "Add to bill" primary pill button
class VoiceItemEntrySheet extends ConsumerStatefulWidget {
  final List<Product> products;

  const VoiceItemEntrySheet({super.key, required this.products});

  static Future<void> show(BuildContext context, List<Product> products) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoiceItemEntrySheet(products: products),
    );
  }

  @override
  ConsumerState<VoiceItemEntrySheet> createState() =>
      _VoiceItemEntrySheetState();
}

class _VoiceItemEntrySheetState extends ConsumerState<VoiceItemEntrySheet>
    with SingleTickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  late AnimationController _pulseController;
  bool _isListening = false;
  String _partialText = '';
  List<ParsedBillItem> _parsedItems = [];
  List<String> _unresolvedFragments = [];
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _startListening();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    final speechService = ref.read(speechInputServiceProvider);
    final voiceLang = ref.read(assistantNotifierProvider).currentLanguage;
    final locale = voiceLang.inputLocaleId;

    setState(() {
      _isListening = true;
      _statusMessage = null;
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Match "$fragment" to Product',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: widget.products.length,
                itemBuilder: (ctx, i) {
                  final p = widget.products[i];
                  return ListTile(
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Stock: ${p.stock.toInt()} ${ctx.formatUnit(p.unit)} • ₹${p.sellingPrice.toStringAsFixed(0)}',
                      style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                    ),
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pull handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colors.outline.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
            ),

            // Sheet Title & Close
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconBadge(
                      icon: Icons.mic_rounded,
                      size: 34,
                      iconSize: 18,
                      radius: 10,
                      color: colors.primary,
                      backgroundColor: colors.primary.withValues(alpha: 0.12),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Voice Item Entry',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                CircleIconButton(
                  icon: Icons.close_rounded,
                  size: 32,
                  iconSize: 18,
                  backgroundColor: colors.surfaceContainerHighest,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Pulsing Voice Orb & Live State
            Center(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final scale = _isListening
                      ? 1.0 + (_pulseController.value * 0.12)
                      : 1.0;
                  return Transform.scale(
                    scale: scale,
                    child: GestureDetector(
                      onTap: _isListening ? _stopListening : _startListening,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: _isListening
                              ? HeroGradient.of(context)
                              : LinearGradient(
                                  colors: [
                                    colors.surfaceContainerHighest,
                                    colors.surfaceContainerHighest,
                                  ],
                                ),
                          shape: BoxShape.circle,
                          boxShadow: _isListening
                              ? [
                                  BoxShadow(
                                    color:
                                        colors.primary.withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 32,
                          color: _isListening ? Colors.white : colors.primary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            // State label & live transcript
            Center(
              child: Text(
                _isListening
                    ? (_partialText.isEmpty ? 'Listening...' : _partialText)
                    : (_statusMessage ??
                        'Tap mic to speak items, e.g. "2 sugar 1 oil"'),
                style: TextStyle(
                  fontSize: _isListening && _partialText.isNotEmpty ? 15 : 12.5,
                  fontWeight:
                      _isListening ? FontWeight.w800 : FontWeight.w500,
                  color: _isListening ? colors.primary : colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 16),

            // Text fallback field with search button
            Container(
              height: 46,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(
                  color: colors.outline.withValues(alpha: 0.18),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.keyboard_alt_outlined,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(fontSize: 13.5),
                      onSubmitted: _parseText,
                      decoration: InputDecoration(
                        hintText: 'Speak or type: e.g. 2 sugar, 1 oil',
                        hintStyle: TextStyle(
                          fontSize: 12.5,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    color: colors.primary,
                    onPressed: () => _parseText(_textController.text),
                  ),
                ],
              ),
            ),

            // Parsed Items as Editable Cards
            if (_parsedItems.isNotEmpty || _unresolvedFragments.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Recognized Items (${_parsedItems.length}):',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ..._parsedItems.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final product = item.product;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSurfaceContainerHigh
                          : AppColors.lightSurfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.outline.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.hasResolvedProduct
                              ? Icons.check_circle_rounded
                              : Icons.help_outline_rounded,
                          size: 18,
                          color: item.hasResolvedProduct
                              ? semantics.success
                              : semantics.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            product?.name ?? item.rawFragment,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Quantity stepper inside parsed card
                        if (product != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleIconButton(
                                icon: Icons.remove_rounded,
                                size: 26,
                                iconSize: 14,
                                backgroundColor:
                                    colors.surfaceContainerHighest,
                                onTap: () {
                                  setState(() {
                                    if (item.quantity > 1.0) {
                                      _parsedItems[idx] = ParsedBillItem(
                                        product: product,
                                        quantity: item.quantity - 1.0,
                                        unit: item.unit,
                                        confidence: item.confidence,
                                        rawFragment: item.rawFragment,
                                      );
                                    } else {
                                      _parsedItems.removeAt(idx);
                                    }
                                  });
                                },
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  '${item.quantity.toInt()} ${context.formatUnit(product.unit)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              CircleIconButton(
                                icon: Icons.add_rounded,
                                size: 26,
                                iconSize: 14,
                                backgroundColor: colors.primary,
                                iconColor: Colors.white,
                                onTap: () {
                                  setState(() {
                                    _parsedItems[idx] = ParsedBillItem(
                                      product: product,
                                      quantity: item.quantity + 1.0,
                                      unit: item.unit,
                                      confidence: item.confidence,
                                      rawFragment: item.rawFragment,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                        const SizedBox(width: 6),
                        CircleIconButton(
                          icon: Icons.close_rounded,
                          size: 26,
                          iconSize: 14,
                          backgroundColor: Colors.transparent,
                          iconColor: colors.onSurfaceVariant,
                          onTap: () {
                            setState(() => _parsedItems.removeAt(idx));
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // Unresolved fragments as outlined action chips
              if (_unresolvedFragments.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      _unresolvedFragments.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final frag = entry.value;

                    return PressableScale(
                      onTap: () =>
                          _showProductPickerForFragment(idx, frag),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: semantics.warningContainer
                              .withValues(alpha: 0.5),
                          borderRadius:
                              BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: semantics.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: semantics.warning,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Unknown: "$frag" (Pick product)',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: semantics.onWarningContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],

            const SizedBox(height: 20),

            // Full-width Primary "Add to Bill" Button
            PressableScale(
              onTap: _parsedItems.any((i) => i.hasResolvedProduct)
                  ? _addAllToCart
                  : null,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: _parsedItems.any((i) => i.hasResolvedProduct)
                      ? HeroGradient.of(context)
                      : null,
                  color: _parsedItems.any((i) => i.hasResolvedProduct)
                      ? null
                      : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  boxShadow: _parsedItems.any((i) => i.hasResolvedProduct)
                      ? [
                          BoxShadow(
                            color: colors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_shopping_cart_rounded,
                      size: 18,
                      color: _parsedItems.any((i) => i.hasResolvedProduct)
                          ? Colors.white
                          : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Add ${_parsedItems.where((i) => i.hasResolvedProduct).length} Items to Bill',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _parsedItems.any((i) => i.hasResolvedProduct)
                            ? Colors.white
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
