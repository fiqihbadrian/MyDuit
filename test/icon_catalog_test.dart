import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:my_duit/services/ai_actions.dart';
import 'package:my_duit/services/database_service.dart';
import 'package:my_duit/services/icon_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('myduit_icon_test');
    Hive.init(tmp.path);
  });

  setUp(() async {
    for (final name in [
      DatabaseService.categoriesBox,
      DatabaseService.walletsBox,
    ]) {
      await Hive.openBox(name);
      await Hive.box(name).clear();
    }
  });

  test('katalog icon Material memuat semua icon dasar', () async {
    await IconCatalog.ensureLoaded();
    expect(IconCatalog.isLoaded, isTrue);
    expect(IconCatalog.count, greaterThan(2000));
  });

  test('lookup nama Material, alias Indonesia, dan fuzzy', () async {
    await IconCatalog.ensureLoaded();
    expect(IconCatalog.lookup('coffee'), isNotNull);
    expect(IconCatalog.lookup('local_cafe'), IconCatalog.lookup('kopi'));
    expect(IconCatalog.lookup('makan'), IconCatalog.lookup('restaurant'));
    expect(
      IconCatalog.lookup('dompet'),
      IconCatalog.lookup('account_balance_wallet'),
    );
    expect(IconCatalog.lookup('Icons.savings'), IconCatalog.lookup('savings'));
    expect(IconCatalog.lookup('rocket'), isNotNull);
    expect(
      IconCatalog.lookup('0x' + IconCatalog.lookup('pets')!.toRadixString(16)),
      IconCatalog.lookup('pets'),
    );
    expect(IconCatalog.lookup('icon yang tidak ada'), isNull);
  });

  test('search menemukan nama dan alias', () async {
    await IconCatalog.ensureLoaded();
    expect(IconCatalog.search('rocket'), contains('rocket_launch'));
    expect(IconCatalog.search('kopi'), contains('local_cafe'));
    expect(IconCatalog.search('pets'), contains('pets'));
  });

  test('resolve mengembalikan fallback untuk nama tak dikenal', () async {
    final fallback = IconCatalog.lookup('category')!;
    expect(
      await IconCatalog.resolve('tidak_ada_icon_xyz', fallback: fallback),
      fallback,
    );
    expect(await IconCatalog.resolve('coffee'), IconCatalog.lookup('coffee'));
  });

  test('AI bisa menambah & mengubah icon kategori dan dompet', () async {
    await IconCatalog.ensureLoaded();
    final addCat = AiAction.fromMap({
      'tool': 'add_category',
      'args': {'name': 'Kopi', 'type': 'expense', 'icon': 'kopi'},
    });
    await AiActions.apply(addCat);
    final added = DatabaseService.getCategories().firstWhere(
      (c) => c['name'] == 'Kopi',
    );
    expect(added['icon'], IconCatalog.lookup('coffee'));

    final updCat = AiAction.fromMap({
      'tool': 'update_category',
      'args': {
        'id': added['id'],
        'changes': {'icon': 'rocket'},
      },
    });
    await AiActions.apply(updCat);
    final updated = DatabaseService.getCategory(added['id'])!;
    expect(updated['icon'], IconCatalog.lookup('rocket'));

    final addWallet = AiAction.fromMap({
      'tool': 'add_wallet',
      'args': {'name': 'Dana Darurat', 'balance': 0, 'icon': 'savings'},
    });
    await AiActions.apply(addWallet);
    final w = DatabaseService.getWallets().firstWhere(
      (w) => w['name'] == 'Dana Darurat',
    );
    expect(w['icon'], IconCatalog.lookup('savings'));

    final updWallet = AiAction.fromMap({
      'tool': 'update_wallet',
      'args': {
        'id': w['id'],
        'changes': {'icon': 'bank'},
      },
    });
    await AiActions.apply(updWallet);
    final wu = DatabaseService.getWallet(w['id'])!;
    expect(wu['icon'], IconCatalog.lookup('account_balance'));
  });
}
