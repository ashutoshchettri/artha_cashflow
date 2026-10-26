import 'package:material_ui/material_ui.dart';

import '../../core/utils/billing_cycle.dart';

/// Icon choices for a subscription, keyed by the value stored in
/// `subscriptions.icon_key`.
const Map<String, IconData> kSubscriptionIcons = {
  'streaming': Icons.live_tv_rounded,
  'video': Icons.smart_display_rounded,
  'music': Icons.music_note_rounded,
  'ai': Icons.auto_awesome_rounded,
  'code': Icons.code_rounded,
  'cloud': Icons.cloud_rounded,
  'software': Icons.apps_rounded,
  'gaming': Icons.sports_esports_rounded,
  'reading': Icons.menu_book_rounded,
  'fitness': Icons.fitness_center_rounded,
  'phone': Icons.smartphone_rounded,
  'internet': Icons.wifi_rounded,
  'other': Icons.autorenew_rounded,
};

IconData subscriptionIcon(String? key) =>
    kSubscriptionIcons[key] ?? Icons.autorenew_rounded;

/// A well-known service offered as a shortcut when adding a subscription.
///
/// Only the name, icon and usual billing cycle are prefilled. Prices vary
/// by plan and country, so the amount is always entered by the user.
class SubscriptionPreset {
  final String name;
  final String iconKey;
  final BillingCycle cycle;

  const SubscriptionPreset(
    this.name,
    this.iconKey, [
    this.cycle = BillingCycle.monthly,
  ]);
}

const List<SubscriptionPreset> kSubscriptionPresets = [
  SubscriptionPreset('Netflix', 'streaming'),
  SubscriptionPreset('Spotify', 'music'),
  SubscriptionPreset('YouTube Premium', 'video'),
  SubscriptionPreset('Claude', 'ai'),
  SubscriptionPreset('ChatGPT', 'ai'),
  SubscriptionPreset('GitHub Copilot', 'code'),
  SubscriptionPreset('Google One', 'cloud'),
  SubscriptionPreset('iCloud+', 'cloud'),
  SubscriptionPreset('Amazon Prime', 'streaming'),
  SubscriptionPreset('Disney+', 'streaming'),
  SubscriptionPreset('Apple Music', 'music'),
  SubscriptionPreset('Microsoft 365', 'software', BillingCycle.yearly),
  SubscriptionPreset('Adobe Creative Cloud', 'software'),
  SubscriptionPreset('Canva Pro', 'software', BillingCycle.yearly),
  SubscriptionPreset('Notion', 'software'),
  SubscriptionPreset('Xbox Game Pass', 'gaming'),
  SubscriptionPreset('PlayStation Plus', 'gaming'),
  SubscriptionPreset('Mobile data pack', 'phone'),
  SubscriptionPreset('Internet', 'internet'),
  SubscriptionPreset('Gym', 'fitness'),
];
