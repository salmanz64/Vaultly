import 'package:flutter/material.dart';

/// Categories store an icon *name* in SQLite rather than an `IconData` code
/// point. This keeps the database stable across Flutter upgrades.
abstract final class AppIcons {
  static const Map<String, IconData> byName = {
    'restaurant': Icons.restaurant_rounded,
    'shopping_basket': Icons.shopping_basket_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'home': Icons.home_rounded,
    'bolt': Icons.bolt_rounded,
    'movie': Icons.movie_rounded,
    'favorite': Icons.favorite_rounded,
    'school': Icons.school_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'flight': Icons.flight_rounded,
    'spa': Icons.spa_rounded,
    'trending_up': Icons.trending_up_rounded,
    'category': Icons.category_rounded,
    'payments': Icons.payments_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'upi': Icons.qr_code_rounded,
    'cash': Icons.money_rounded,
    'card': Icons.credit_card_rounded,
    'bank': Icons.account_balance_rounded,
    'other': Icons.more_horiz_rounded,
    'today': Icons.today_rounded,
    'receipt': Icons.receipt_long_rounded,
    'calendar': Icons.calendar_month_rounded,
    'pie': Icons.pie_chart_rounded,
    'wallet': Icons.wallet_rounded,
    'savings': Icons.savings_rounded,
    'shield': Icons.shield_rounded,
    'dark': Icons.dark_mode_rounded,
    'light': Icons.light_mode_rounded,
    'system': Icons.brightness_auto_rounded,
    'info': Icons.info_rounded,
    'add': Icons.add_rounded,
    'search': Icons.search_rounded,
    'filter': Icons.tune_rounded,
    'chevron': Icons.chevron_right_rounded,
    'back': Icons.arrow_back_rounded,
    'sms': Icons.sms_rounded,
    'verified': Icons.verified_user_rounded,
    'delete': Icons.delete_outline_rounded,
    'sparkle': Icons.auto_awesome_rounded,
  };

  static IconData fromName(String name) => byName[name] ?? Icons.category_rounded;
}
