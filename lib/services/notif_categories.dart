import 'package:flutter/material.dart';

import 'database_service.dart';
import 'ewallet_catalog.dart';

/// Direction-correct categories for captured notifications.
///
/// A push never says what the money was for, only which app sent it, so the app
/// is the only honest basis for a category. Every linked app therefore gets its
/// own income and expense category — "Masuk BCA", "Keluar BCA" — instead of the
/// capture landing in whichever category happened to come first. An incoming
/// bank transfer filed under "Gaji" is worse than no category at all: it is
/// wrong in a way that survives every later report.
class NotifCategories {
  const NotifCategories._();

  static const int incomeColor = 0xFF19D600;
  static const int expenseColor = 0xFFAFCBEE;

  /// Stable across runs, so an id pushed to the notification listener never
  /// dangles after a restart.
  static String idFor(String packageName, String type) =>
      'cat_auto_${packageName.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_')}_$type';

  static String nameFor(String packageName, String type) {
    final label = EWalletCatalog.labelFor(packageName) ?? packageName;
    return type == 'income' ? 'Masuk $label' : 'Keluar $label';
  }

  static String? labelFor(String packageName) => EWalletCatalog.labelFor(packageName);

  /// Removes auto categories that no longer belong to a supported app.
  ///
  /// Narrowing the app catalogue leaves behind the categories generated for
  /// everything that used to be linkable, and they would sit in the category
  /// list forever. Any category a transaction still points at is kept, so
  /// existing records never lose their label.
  static Future<int> prune() async {
    final used = <String>{};
    for (final tx in DatabaseService.getTransactions()) {
      final id = tx['categoryId'];
      if (id is String) used.add(id);
    }

    var removed = 0;
    for (final category in DatabaseService.getCategories()) {
      final id = category['id'] as String?;
      if (id == null || category['auto'] != true) continue;

      final source = category['sourceApp'] as String?;
      if (source != null && EWalletCatalog.supports(source)) continue;
      if (used.contains(id)) continue;

      await DatabaseService.deleteCategory(id);
      removed++;
    }
    return removed;
  }

  /// Creates the category on first use and returns its id.
  static Future<String> ensure(String packageName, String type) async {
    final id = idFor(packageName, type);
    if (DatabaseService.getCategory(id) != null) return id;

    await DatabaseService.putCategory({
      'id': id,
      'name': nameFor(packageName, type),
      'icon': (type == 'income' ? Icons.south_west : Icons.north_east).codePoint,
      'color': type == 'income' ? incomeColor : expenseColor,
      'type': type,
      'auto': true,
      'sourceApp': packageName,
    });
    return id;
  }
}
