import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../domain/services/domain_providers.dart';
import '../../domain/services/purchase_draft_service.dart';

/// Reactive stream of all purchase drafts
final allPurchaseDraftsProvider = StreamProvider<List<PurchaseDraft>>((ref) {
  final repo = ref.watch(purchaseDraftRepositoryProvider);
  return repo.watchAllDrafts();
});

/// Family provider to fetch draft detail with items
final purchaseDraftDetailProvider =
    FutureProvider.family<PurchaseDraftWithItems?, int>((ref, draftId) async {
  final service = ref.watch(purchaseDraftServiceProvider);
  return service.getDraftDetail(draftId);
});
