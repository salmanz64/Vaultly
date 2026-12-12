import '../domain/enums.dart';

/// Immutable seed definition for a category. `colorValue` is an ARGB int so it
/// can be persisted directly by Drift.
class DefaultCategory {
  const DefaultCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.colorValue,
    this.type = TransactionType.expense,
    this.suggestedBudgetMinor = 0,
  });

  final String id;
  final String name;
  final String iconName;
  final int colorValue;
  final TransactionType type;
  final int suggestedBudgetMinor;
}

/// The 14 out-of-the-box categories requested for an India-first tracker.
/// IDs are stable so future updates can seed only missing rows.
const List<DefaultCategory> kDefaultCategories = [
  DefaultCategory(
    id: 'cat_food',
    name: 'Food & Dining',
    iconName: 'restaurant',
    colorValue: 0xFFFF8A65,
    suggestedBudgetMinor: 400000,
  ),
  DefaultCategory(
    id: 'cat_groceries',
    name: 'Groceries',
    iconName: 'shopping_basket',
    colorValue: 0xFF66BB6A,
    suggestedBudgetMinor: 200000,
  ),
  DefaultCategory(
    id: 'cat_transport',
    name: 'Transportation',
    iconName: 'directions_car',
    colorValue: 0xFF42A5F5,
    suggestedBudgetMinor: 150000,
  ),
  DefaultCategory(
    id: 'cat_shopping',
    name: 'Shopping',
    iconName: 'shopping_bag',
    colorValue: 0xFFAB47BC,
    suggestedBudgetMinor: 200000,
  ),
  DefaultCategory(
    id: 'cat_rent',
    name: 'Rent',
    iconName: 'home',
    colorValue: 0xFF5C6BC0,
    suggestedBudgetMinor: 750000,
  ),
  DefaultCategory(
    id: 'cat_bills',
    name: 'Bills & Utilities',
    iconName: 'bolt',
    colorValue: 0xFFFFCA28,
  ),
  DefaultCategory(
    id: 'cat_entertainment',
    name: 'Entertainment',
    iconName: 'movie',
    colorValue: 0xFFEC407A,
  ),
  DefaultCategory(
    id: 'cat_healthcare',
    name: 'Healthcare',
    iconName: 'favorite',
    colorValue: 0xFFEF5350,
  ),
  DefaultCategory(
    id: 'cat_education',
    name: 'Education',
    iconName: 'school',
    colorValue: 0xFF26A69A,
  ),
  DefaultCategory(
    id: 'cat_subscriptions',
    name: 'Subscriptions',
    iconName: 'subscriptions',
    colorValue: 0xFF7E57C2,
    suggestedBudgetMinor: 50000,
  ),
  DefaultCategory(
    id: 'cat_travel',
    name: 'Travel',
    iconName: 'flight',
    colorValue: 0xFF29B6F6,
  ),
  DefaultCategory(
    id: 'cat_personal_care',
    name: 'Personal Care',
    iconName: 'spa',
    colorValue: 0xFF26C6DA,
  ),
  DefaultCategory(
    id: 'cat_investments',
    name: 'Investments',
    iconName: 'trending_up',
    colorValue: 0xFF9CCC65,
  ),
  DefaultCategory(
    id: 'cat_other',
    name: 'Other',
    iconName: 'category',
    colorValue: 0xFF90A4AE,
  ),
  DefaultCategory(
    id: 'cat_salary',
    name: 'Salary',
    iconName: 'payments',
    colorValue: 0xFF2E7D32,
    type: TransactionType.income,
  ),
  DefaultCategory(
    id: 'cat_refunds',
    name: 'Refunds',
    iconName: 'account_balance_wallet',
    colorValue: 0xFF00897B,
    type: TransactionType.income,
  ),
];

/// Merchant → category seeds for Phase 6. They are seeded now so the schema
/// and DAO are exercised end-to-end from day one.
const Map<String, String> kDefaultMerchantMappings = {
  'swiggy': 'cat_food',
  'zomato': 'cat_food',
  'dominos': 'cat_food',
  'uber': 'cat_transport',
  'ola': 'cat_transport',
  'rapido': 'cat_transport',
  'amazon': 'cat_shopping',
  'flipkart': 'cat_shopping',
  'myntra': 'cat_shopping',
  'netflix': 'cat_subscriptions',
  'spotify': 'cat_subscriptions',
  'bigbasket': 'cat_groceries',
  'blinkit': 'cat_groceries',
  'zepto': 'cat_groceries',
  'apollo pharmacy': 'cat_healthcare',
  'medplus': 'cat_healthcare',
};
