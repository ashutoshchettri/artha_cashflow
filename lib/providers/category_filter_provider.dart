import 'package:flutter_riverpod/legacy.dart';

/// Which category (if any) the Home page's transaction list and overview
/// totals are filtered to. `null` means "all categories".
final homeCategoryFilterProvider =
    StateProvider.autoDispose<int?>((ref) => null);

/// Which category (if any) the Insights page's expense breakdown is
/// filtered to. `null` means "all categories".
final insightsCategoryFilterProvider =
    StateProvider.autoDispose<int?>((ref) => null);
