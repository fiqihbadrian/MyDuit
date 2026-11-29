import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';

import 'database_service.dart';
import 'ewallet_catalog.dart';
import 'notif_categories.dart';

/// An app the user can attach to a wallet.
class LinkedApp {
  final String packageName;
  final String label;

  const LinkedApp({required this.packageName, required this.label});
}

/// One notification the Android listener captured and parsed.
class DetectedNotif {
  final String id;
  final String packageName;
  final String appLabel;
  final String title;
  final String body;
  final double? amount;
  final String type;
  final String? merchant;
  final String walletId;
  final String walletName;
  final String? categoryId;
  final DateTime postedAt;
  final String status;

  /// `notif` for something the listener read off the shade, `share` for a
  /// receipt the user sent in through "Bagikan".
  final String via;

  /// A receipt shared as a picture, copied into the app's own storage.
  final String? imagePath;

  const DetectedNotif({
    required this.id,
    required this.packageName,
    required this.appLabel,
    required this.title,
    required this.body,
    required this.amount,
    required this.type,
    required this.merchant,
    required this.walletId,
    required this.walletName,
    required this.categoryId,
    required this.postedAt,
    required this.status,
    this.via = 'notif',
    this.imagePath,
  });

  factory DetectedNotif.fromJson(Map<String, dynamic> json) {
    return DetectedNotif(
      id: json['id'] as String? ?? '',
      packageName: json['package'] as String? ?? '',
      appLabel: json['app'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble(),
      type: json['type'] as String? ?? 'expense',
      merchant: json['merchant'] as String?,
      walletId: json['walletId'] as String? ?? '',
      walletName: json['walletName'] as String? ?? '',
      categoryId: json['categoryId'] as String?,
      postedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['postedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      ),
      status: json['status'] as String? ?? 'pending',
      via: json['via'] as String? ?? 'notif',
      imagePath: json['imagePath'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'package': packageName,
        'app': appLabel,
        'title': title,
        'body': body,
        'amount': amount,
        'type': type,
        'merchant': merchant,
        'walletId': walletId,
        'walletName': walletName,
        'categoryId': categoryId,
        'postedAt': postedAt.millisecondsSinceEpoch,
        'status': status,
        'via': via,
        'imagePath': imagePath,
      };

  bool get isShare => via == 'share';

  bool get hasAmount => amount != null && amount! > 0;

  /// Best available one-liner for the transaction description.
  String get label {
    if (merchant != null && merchant!.trim().isNotEmpty) return merchant!.trim();
    if (title.isNotEmpty) return title;
    if (body.isNotEmpty) return body;
    return appLabel.isEmpty ? 'Transaksi' : appLabel;
  }
}

class NotifSyncResult {
  final bool accessGranted;

  /// Captures that became transactions on their own.
  final List<DetectedNotif> recorded;

  /// Captures that still need the user, in the order they arrived.
  final List<DetectedNotif> pending;

  const NotifSyncResult({
    this.accessGranted = false,
    this.recorded = const [],
    this.pending = const [],
  });

  int get recordedCount => recorded.length;

  int get pendingCount => pending.length;

  bool get isEmpty => recorded.isEmpty && pending.isEmpty;

  /// The first capture that came in through "Bagikan", if any.
  ///
  /// Shares get their own confirmation because the user is looking at the app
  /// when they happen: a silent success after an explicit tap reads as a
  /// failure.
  DetectedNotif? get shared {
    for (final event in recorded) {
      if (event.isShare) return event;
    }
    for (final event in pending) {
      if (event.isShare) return event;
    }
    return null;
  }
}

/// Talks to the Android notification listener and turns captured events into
/// transactions.
class NotificationService {
  NotificationService._();

  static const MethodChannel _channel = MethodChannel('myuang/notif');

  /// Android-only feature. Everywhere else the channel is absent, so each call
  /// degrades to a no-op instead of throwing.
  static bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static final StreamController<NotifSyncResult> _shareController =
      StreamController<NotifSyncResult>.broadcast();

  /// Fires when the user shares a receipt into MyUang while the app is already
  /// in front. A share that *launched* the app arrives through the ordinary
  /// startup sync instead, because Dart has not subscribed yet at that point.
  static Stream<NotifSyncResult> get onShare => _shareController.stream;

  static bool _listening = false;

  /// Wires the platform callback. Safe to call more than once.
  static void listen() {
    if (_listening || !isSupported) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'shareReceived') return null;
      final result = await sync();
      if (!_shareController.isClosed) _shareController.add(result);
      return null;
    });
  }

  /// Runs [action] and swallows anything the platform bridge throws.
  ///
  /// Notification capture is a convenience layered on top of the wallet form.
  /// A dead channel, an unregistered plugin or a device quirk must never stop
  /// the user from saving a wallet, so every entry point goes through here.
  static Future<T?> _guard<T>(Future<T> Function() action) async {
    if (!isSupported) return null;
    try {
      return await action();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> isAccessGranted() async {
    final granted = await _guard(() => _channel.invokeMethod<bool>('isAccessGranted'));
    return granted ?? false;
  }

  static Future<void> openAccessSettings() async {
    await _guard(() => _channel.invokeMethod<void>('openAccessSettings'));
  }

  static Future<List<LinkedApp>> installedApps() async {
    final raw = await _guard(() => _channel.invokeMethod<String>('listApps'));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .cast<Map<dynamic, dynamic>>()
          .map((entry) => LinkedApp(
                packageName: entry['package'] as String? ?? '',
                label: entry['label'] as String? ?? '',
              ))
          .where((app) => app.packageName.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Pushes the wallet links and default categories the listener needs to
  /// resolve a captured notification without waking Flutter.
  static Future<void> syncConfig() async {
    await _guard(() async {
      final links = <String, String>{};
      final names = <String, String>{};

      for (final wallet in DatabaseService.getWallets()) {
        final id = wallet['id'] as String?;
        if (id == null) continue;
        names[id] = wallet['name'] as String? ?? 'Wallet';

        final linked = wallet['linkedApps'];
        if (linked is List) {
          for (final entry in linked) {
            // Only the curated apps reach the listener. Links made when the
            // picker offered every installed app are still on the wallet —
            // and are still shown so they can be removed — but honouring them
            // here is what turned capture into a firehose of chat and game
            // notifications.
            if (entry is String &&
                entry.isNotEmpty &&
                EWalletCatalog.supports(entry)) {
              links[entry] = id;
            }
          }
        }
      }

      // Clears out categories left by apps that are no longer captured, so the
      // category list stays a reflection of what the app actually does.
      await NotifCategories.prune();

      final expense = DatabaseService.getCategories(type: 'expense');
      final income = DatabaseService.getCategories(type: 'income');

      // One direction-correct category per linked app. This is what keeps a
      // capture filed by its source rather than by whichever category happens
      // to be first, and it is done here so the listener can attach the id
      // without Flutter running.
      final appCategories = <String, Map<String, String>>{};
      for (final packageName in links.keys) {
        appCategories[packageName] = {
          'income': await NotifCategories.ensure(packageName, 'income'),
          'expense': await NotifCategories.ensure(packageName, 'expense'),
        };
      }

      final config = {
        'links': links,
        'wallets': names,
        'categories': {
          'expense': expense.isEmpty ? null : expense.first['id'],
          'income': income.isEmpty ? null : income.first['id'],
        },
        'appCategories': appCategories,
      };

      await _channel.invokeMethod<void>('setConfig', {'json': jsonEncode(config)});
    });
  }

  /// Drains the native queue. Events with a readable amount become transactions
  /// right away; the rest land in the pending box for the user to complete.
  static Future<NotifSyncResult> sync() async {
    if (!await isAccessGranted()) return const NotifSyncResult();

    final raw = await _guard(() => _channel.invokeMethod<String>('drain'));
    if (raw == null || raw.isEmpty) {
      return const NotifSyncResult(accessGranted: true);
    }

    final List<DetectedNotif> events;
    try {
      events = (jsonDecode(raw) as List<dynamic>)
          .cast<Map<dynamic, dynamic>>()
          .map((entry) => DetectedNotif.fromJson(Map<String, dynamic>.from(entry)))
          .toList();
    } catch (_) {
      return const NotifSyncResult(accessGranted: true);
    }

    var recorded = <DetectedNotif>[];
    var pending = <DetectedNotif>[];

    for (final event in events) {
      // The listener marks "auto" from the package link alone, which is all it
      // can see. Dart can also recognise an app named in the text, so the
      // decision is re-made here rather than inherited.
      if (event.hasAmount && await _record(event)) {
        recorded.add(event);
      } else {
        await storePending(event);
        pending.add(event);
      }
    }

    return NotifSyncResult(
      accessGranted: true,
      recorded: recorded,
      pending: pending,
    );
  }

  static Future<bool> _record(DetectedNotif event) async {
    final attribution = _attribute(event);
    final wallet = attribution.wallet;
    if (wallet == null) return false;

    final categoryId = await _resolveCategory(
      event.type,
      attribution.packageName,
      event.categoryId,
    );
    if (categoryId.isEmpty) return false;

    await DatabaseService.addTransaction(
      {
        'type': event.type,
        'walletId': wallet['id'],
        'destinationWalletId': null,
        'categoryId': categoryId,
        'amount': event.amount,
        'description': event.label,
        'attachmentPath': event.imagePath,
        'dateTime': event.postedAt.toIso8601String(),
        'isRecurring': false,
        'recurringPeriod': null,
        'source': event.isShare ? 'share' : 'notification',
        'sourceApp': attribution.packageName.isEmpty ? null : attribution.packageName,
        'notifId': event.id,
      },
      createdAt: event.postedAt.toIso8601String(),
    );
    return true;
  }

  /// Where a capture came from, and the wallet it belongs to.
  ///
  /// Split out because the two questions are asked together but answered by
  /// different evidence, and a capture that names its app in prose still needs
  /// that app to end up on the record — it is what the category is named after.
  static _Attribution _attribute(DetectedNotif event) {
    final direct = DatabaseService.getWallet(event.walletId);
    if (direct != null) return _Attribution(event.packageName, direct);

    // The wallet may have been deleted or re-linked while the event sat queued.
    if (event.packageName.isNotEmpty) {
      for (final wallet in DatabaseService.getWallets()) {
        final linked = wallet['linkedApps'];
        if (linked is List && linked.contains(event.packageName)) {
          return _Attribution(event.packageName, wallet);
        }
      }
    }

    // A share the system did not stamp still usually names its app in the text
    // ("...di aplikasi DANA"). Reading that is the difference between an
    // automatic record and one more item to fill in by hand.
    final label = _mentionedApp(event);
    if (label != null) {
      final packages = EWalletCatalog.packagesFor(label);
      for (final wallet in DatabaseService.getWallets()) {
        final linked = wallet['linkedApps'];
        if (linked is List && linked.any(packages.contains)) {
          return _Attribution(packages.first, wallet);
        }
      }
    }

    return _Attribution(event.packageName, null);
  }

  static String? _mentionedApp(DetectedNotif event) {
    final haystack = '${event.title} ${event.body}'.toLowerCase();
    if (haystack.trim().isEmpty) return null;

    // Longest label first: "ShopeePay" contains "Shopee" and "blu by BCA
    // Digital" contains "BCA", so the shorter name would win and file the
    // capture against the wrong wallet.
    final labels = EWalletCatalog.apps.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final label in labels) {
      if (haystack.contains(label.toLowerCase())) return label;
    }
    return null;
  }

  static Future<String> _resolveCategory(
    String type,
    String packageName,
    String? preferred,
  ) async {
    final categories = DatabaseService.getCategories(type: type);
    if (categories.isEmpty) return '';
    if (preferred != null &&
        preferred.isNotEmpty &&
        categories.any((category) => category['id'] == preferred)) {
      return preferred;
    }

    // A share arrives with whatever the listener could resolve, which is
    // nothing when the sender was unnamed. Now that the app is known, the
    // capture can still be filed by its source instead of by a global default.
    if (packageName.isNotEmpty && EWalletCatalog.supports(packageName)) {
      return NotifCategories.ensure(packageName, type);
    }

    return categories.first['id'] as String;
  }

  // ---- pending queue -------------------------------------------------------

  static Future<void> storePending(DetectedNotif event) async {
    final box = Hive.box(DatabaseService.pendingNotifsBox);
    await box.put(event.id, event.toJson());
  }

  static List<DetectedNotif> pendingList() {
    final box = Hive.box(DatabaseService.pendingNotifsBox);
    final items = box.values
        .cast<Map<dynamic, dynamic>>()
        .map((entry) => DetectedNotif.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
    items.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    return items;
  }

  static int pendingCount() => Hive.box(DatabaseService.pendingNotifsBox).length;

  static Future<void> removePending(String id) async {
    await Hive.box(DatabaseService.pendingNotifsBox).delete(id);
  }
}

/// Which app a capture came from, and the wallet it was filed under.
class _Attribution {
  const _Attribution(this.packageName, this.wallet);

  final String packageName;
  final Map<String, dynamic>? wallet;
}
