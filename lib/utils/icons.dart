import 'package:flutter/material.dart';

/// Map our string-based icon tokens to Material symbols. Storing tokens
/// in the DB (instead of code points) keeps us safe across icon-font
/// changes.
IconData iconFor(String token) {
  switch (token) {
    case 'wallet':
      return Icons.account_balance_wallet_rounded;
    case 'bank':
      return Icons.account_balance_rounded;
    case 'card':
      return Icons.credit_card_rounded;
    case 'piggy':
      return Icons.savings_rounded;
    case 'restaurant':
      return Icons.restaurant_rounded;
    case 'cart':
      return Icons.shopping_cart_rounded;
    case 'car':
      return Icons.directions_car_rounded;
    case 'receipt':
      return Icons.receipt_long_rounded;
    case 'bag':
      return Icons.shopping_bag_rounded;
    case 'heart':
      return Icons.favorite_rounded;
    case 'sparkles':
      return Icons.auto_awesome_rounded;
    case 'home':
      return Icons.home_rounded;
    case 'work':
      return Icons.work_rounded;
    case 'briefcase':
      return Icons.business_center_rounded;
    case 'gift':
      return Icons.card_giftcard_rounded;
    case 'investment':
      return Icons.trending_up_rounded;
    case 'loan':
      return Icons.request_quote_rounded;
    default:
      return Icons.circle_outlined;
  }
}

const availableIconTokens = <String>[
  'wallet',
  'bank',
  'card',
  'piggy',
  'restaurant',
  'cart',
  'car',
  'receipt',
  'bag',
  'heart',
  'sparkles',
  'home',
  'work',
  'briefcase',
  'gift',
  'investment',
  'loan',
];

const palette = <int>[
  0xFF0E8388,
  0xFF34C28A,
  0xFFEF5C5C,
  0xFFF2A93B,
  0xFF6C7BFF,
  0xFFC56AE0,
  0xFFFF7FA8,
  0xFF8B9A7B,
  0xFF4A6FA5,
  0xFFE07A5F,
];
