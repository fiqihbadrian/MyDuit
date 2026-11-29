import 'package:hive/hive.dart';

part 'transaction_model.g.dart';

@HiveType(typeId: 2)
class TransactionModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String type; // 'income', 'expense', 'transfer'

  @HiveField(2)
  String walletId;

  @HiveField(3)
  String? destinationWalletId;

  @HiveField(4)
  String categoryId;

  @HiveField(5)
  double amount;

  @HiveField(6)
  String description;

  @HiveField(7)
  String? attachmentPath;

  @HiveField(8)
  DateTime dateTime;

  @HiveField(9)
  bool isRecurring;

  @HiveField(10)
  String? recurringPeriod; // 'daily', 'weekly', 'monthly', 'yearly'

  @HiveField(11)
  DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.type,
    required this.walletId,
    this.destinationWalletId,
    required this.categoryId,
    required this.amount,
    required this.description,
    this.attachmentPath,
    required this.dateTime,
    this.isRecurring = false,
    this.recurringPeriod,
    required this.createdAt,
  });
}
