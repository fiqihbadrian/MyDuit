import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'wallet_detail_page.dart';
import 'services/database_service.dart';
import 'services/app_strings.dart';
import 'add_wallet_page.dart';
import 'edit_wallet_page.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  List<Map<String, dynamic>> wallets = [];
  double totalBalance = 0;
  bool isReorderMode = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      wallets = DatabaseService.getWallets();
      totalBalance = DatabaseService.getTotalBalance();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isReorderMode ? 'Atur Posisi Wallet' : 'Wallet',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: isReorderMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    isReorderMode = false;
                    _loadData(); // Reload to cancel changes
                  });
                },
              )
            : null,
        actions: [
          if (isReorderMode)
            IconButton(
              icon: const Icon(Icons.check, color: Color(0xFFAFCBEE)),
              onPressed: () async {
                // Save new order
                await DatabaseService.updateWalletOrders(wallets);
                setState(() {
                  isReorderMode = false;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✓ Urutan wallet berhasil disimpan'),
                    backgroundColor: Color(0xFF19D600),
                  ),
                );
              },
            )
          else ...[
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddWalletPage()),
                );
                if (result == true) {
                  _loadData();
                }
              },
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'reorder') {
                  setState(() {
                    isReorderMode = true;
                  });
                } else if (value == 'sort_name') {
                  setState(() {
                    wallets.sort((a, b) => a['name'].compareTo(b['name']));
                  });
                } else if (value == 'sort_balance') {
                  setState(() {
                    wallets.sort((a, b) => b['balance'].compareTo(a['balance']));
                  });
                } else if (value == 'manage') {
                  _showManageWalletsDialog();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'reorder',
                  child: Row(
                    children: [
                      Icon(Icons.drag_indicator, size: 20, color: Color(0xFFAFCBEE)),
                      SizedBox(width: 12),
                      Text('Atur Posisi'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'sort_name',
                  child: Row(
                    children: [
                      Icon(Icons.sort_by_alpha, size: 20),
                      SizedBox(width: 12),
                      Text('Sort A-Z'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'sort_balance',
                  child: Row(
                    children: [
                      Icon(Icons.account_balance_wallet, size: 20),
                      SizedBox(width: 12),
                      Text('Sort by Balance'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'manage',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline, size: 20),
                      const SizedBox(width: 12),
                      Text(AppStrings.myWallets),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: isReorderMode ? _buildReorderModeBody() : _buildNormalModeBody(),
    );
  }

  Widget _buildNormalModeBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        children: [
          // Total Balance Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(16),
            ),
            width: double.infinity,
            child: Column(
              children: [
                Text(
                  AppStrings.totalBalance,
                  style: TextStyle(color: const Color(0xFFA1A1A6), fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  'Rp ${_formatNumber(totalBalance)}',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
              ],
            ),
          ),
          // Wallets Grid
          _buildWalletsGrid(),
        ],
      ),
    );
  }

  Widget _buildReorderModeBody() {
    return Column(
      children: [
        // Reorder Mode Info
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFAFCBEE).withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFAFCBEE).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFFAFCBEE)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tekan dan tahan kartu, lalu geser untuk mengubah posisi',
                  style: TextStyle(color: const Color(0xFFA1A1A6), fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        // Reorderable List
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            itemCount: wallets.length,
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (newIndex > oldIndex) {
                  newIndex -= 1;
                }
                final item = wallets.removeAt(oldIndex);
                wallets.insert(newIndex, item);
              });
            },
            itemBuilder: (context, index) {
              final wallet = wallets[index];
              return Container(
                key: ValueKey(wallet['id']),
                margin: const EdgeInsets.only(bottom: 12),
                child: _buildReorderWalletCard(wallet),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWalletsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1,
        ),
        itemCount: wallets.length,
        itemBuilder: (context, index) {
          final wallet = wallets[index];
          return _buildWalletCard(wallet);
        },
      ),
    );
  }


  Widget _buildWalletCard(Map<String, dynamic> wallet) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WalletDetailPage(
              walletId: wallet['id'],
              walletName: wallet['name'],
              balance: wallet['balance'].toDouble(),
              walletColor: Color(wallet['color']),
              walletIcon: IconData(wallet['icon'], fontFamily: 'MaterialIcons'),
            ),
          ),
        );
        _loadData();
      },
      child: Container(
        decoration: BoxDecoration(
          color: Color(wallet['color']).withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Color(wallet['color']).withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Color(wallet['color']).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      IconData(wallet['icon'], fontFamily: 'MaterialIcons'),
                      color: Color(wallet['color']),
                      size: 28,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    wallet['name'],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFFFFFF),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Rp ${_formatNumber(wallet['balance'])}',
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFA1A1A6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, size: 20, color: const Color(0xFFA1A1A6)),
                onSelected: (value) async {
                  if (value == 'edit') {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditWalletPage(
                          walletId: wallet['id'],
                          currentName: wallet['name'],
                          currentBalance: wallet['balance'].toDouble(),
                          currentIcon: wallet['icon'],
                          currentColor: wallet['color'],
                        ),
                      ),
                    );
                    if (result == true) {
                      _loadData();
                    }
                  } else if (value == 'delete') {
                    _confirmDeleteWallet(wallet['id'], wallet['name']);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 18, color: Color(0xFFEF4444)),
                        SizedBox(width: 8),
                        Text('Hapus', style: TextStyle(color: Color(0xFFEF4444))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReorderWalletCard(Map<String, dynamic> wallet) {
    return Container(
      decoration: BoxDecoration(
        color: Color(wallet['color']).withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Color(wallet['color']).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Color(wallet['color']).withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            IconData(wallet['icon'], fontFamily: 'MaterialIcons'),
            color: Color(wallet['color']),
            size: 24,
          ),
        ),
        title: Text(
          wallet['name'],
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFFFFFFF),
          ),
        ),
        subtitle: Text(
          'Rp ${_formatNumber(wallet['balance'])}',
          style: TextStyle(fontSize: 13, color: const Color(0xFFA1A1A6)),
        ),
        trailing: const Icon(
          Icons.drag_handle,
          color: Color(0xFFAFCBEE),
        ),
      ),
    );
  }

  void _confirmDeleteWallet(String walletId, String walletName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Wallet?'),
        content: Text('Apakah kamu yakin ingin menghapus wallet "$walletName"? Transaksi terkait akan tetap ada.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: TextStyle(color: const Color(0xFFA1A1A6))),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseService.deleteWallet(walletId);
              if (mounted) {
                Navigator.pop(context);
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Wallet berhasil dihapus'),
                    backgroundColor: Color(0xFF19D600),
                  ),
                );
              }
            },
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }

  void _showManageWalletsDialog() {
    // Existing manage wallets dialog code...
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppStrings.myWallets),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: wallets.length,
            itemBuilder: (context, index) {
              final wallet = wallets[index];
              return ListTile(
                leading: Icon(
                  IconData(wallet['icon'], fontFamily: 'MaterialIcons'),
                  color: Color(wallet['color']),
                ),
                title: Text(wallet['name']),
                subtitle: Text('Rp ${_formatNumber(wallet['balance'])}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Color(0xFFEF4444)),
                  onPressed: () {
                    Navigator.pop(context);
                    _confirmDeleteWallet(wallet['id'], wallet['name']);
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  String _formatNumber(dynamic number) {
    final value = number is double ? number : (number as num).toDouble();
    final formatter = NumberFormat('#,###', 'id_ID');
    return formatter.format(value.toInt()).replaceAll(',', '.');
  }
}
