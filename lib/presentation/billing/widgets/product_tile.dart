import 'package:flutter/material.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/database/app_database.dart';

class ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;

  const ProductTile({
    super.key,
    required this.product,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final isOutOfStock = product.stock <= 0;
    final isLowStock = product.stock > 0 && product.stock <= product.safetyStock;

    return Material(
      color: isOutOfStock ? colors.surfaceContainerLow : colors.surface,
      borderRadius: BorderRadius.circular(12),
      elevation: isOutOfStock ? 0 : 1,
      child: InkWell(
        onTap: isOutOfStock ? null : onAdd,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isOutOfStock
                  ? colors.outline.withValues(alpha: 0.15)
                  : colors.outline.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Product Name
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isOutOfStock
                      ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                      : colors.onSurface,
                  height: 1.2,
                ),
              ),

              // Stock Status
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: isOutOfStock
                          ? semantics.error
                          : (isLowStock ? semantics.warning : semantics.success),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      isOutOfStock
                          ? 'Out of stock'
                          : 'Stock: ${product.stock.toStringAsFixed(product.stock % 1 == 0 ? 0 : 1)} ${product.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: isOutOfStock
                            ? semantics.error
                            : (isLowStock ? semantics.warning : colors.onSurfaceVariant),
                        fontWeight: isOutOfStock || isLowStock ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),

              // Price and Add Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      formatRupees(product.sellingPrice),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isOutOfStock
                            ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                            : colors.primary,
                      ),
                    ),
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isOutOfStock
                          ? colors.surfaceContainer
                          : colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: isOutOfStock
                          ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                          : colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
