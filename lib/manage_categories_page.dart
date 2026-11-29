import 'package:flutter/material.dart';
import 'services/app_strings.dart';
import 'services/database_service.dart';
import 'widgets/icon_picker.dart';
import 'widgets/color_picker.dart';

class ManageCategoriesPage extends StatefulWidget {
  const ManageCategoriesPage({super.key});

  @override
  State<ManageCategoriesPage> createState() => _ManageCategoriesPageState();
}

class _ManageCategoriesPageState extends State<ManageCategoriesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Map<String, dynamic>> _incomeCategories = [];
  List<Map<String, dynamic>> _expenseCategories = [];
  List<Map<String, dynamic>> _transferCategories = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadCategories();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadCategories() {
    setState(() {
      _incomeCategories = DatabaseService.getCategories(type: 'income');
      _expenseCategories = DatabaseService.getCategories(type: 'expense');
      _transferCategories = DatabaseService.getCategories(type: 'transfer');
    });
  }

  String _getTabType(int index) {
    switch (index) {
      case 0:
        return 'income';
      case 1:
        return 'expense';
      default:
        return 'transfer';
    }
  }

  void _moveItem(List<Map<String, dynamic>> list, int from, int to) {
    if (to < 0 || to >= list.length || from == to) return;
    setState(() {
      final item = list.removeAt(from);
      list.insert(to, item);
    });
    DatabaseService.updateCategoryOrders(list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      appBar: AppBar(
        title: Text(
          AppStrings.manageCategories,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showAddCategoryDialog(
                defaultType: _getTabType(_tabController.index),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFAFCBEE),
          labelColor: const Color(0xFFAFCBEE),
          unselectedLabelColor: const Color(0xFFB9B9B9),
          tabs: const [
            Tab(text: 'Pemasukan'),
            Tab(text: 'Pengeluaran'),
            Tab(text: 'Transfer'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabBody(0, _incomeCategories),
          _buildTabBody(1, _expenseCategories),
          _buildTabBody(2, _transferCategories),
        ],
      ),
    );
  }

  Widget _buildTabBody(int tabIndex, List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.category_outlined, size: 48, color: const Color(0xFF797979)),
            const SizedBox(height: 12),
            Text(
              'Belum ada kategori',
              style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
            ),
          ],
        ),
      );
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      buildDefaultDragHandles: false,
      onReorder: (oldIndex, newIndex) {
        if (newIndex > oldIndex) newIndex -= 1;
        _moveItem(items, oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        return _buildCategoryItem(items[index], index: index);
      },
    );
  }

  Widget _buildCategoryItem(
    Map<String, dynamic> category, {
    required int index,
  }) {
    return Container(
      key: ValueKey(category['id']),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF212121),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Color(category['color']).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              IconData(category['icon'], fontFamily: 'MaterialIcons'),
              color: Color(category['color']),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              category['name'],
              style: const TextStyle(
                color: const Color(0xFFFFFFFF),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, size: 20, color: const Color(0xFFB9B9B9)),
            onPressed: () => _showEditCategoryDialog(category),
          ),
          IconButton(
            icon: Icon(Icons.delete, size: 20, color: const Color(0xFFB9B9B9)),
            onPressed: () => _showDeleteConfirmation(category),
          ),
          // Drag handle
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.drag_indicator, color: const Color(0xFF797979), size: 22),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddCategoryDialog({String defaultType = 'expense'}) {
    final nameController = TextEditingController();
    String selectedType = defaultType;
    int selectedIcon = Icons.category.codePoint;
    int selectedColor = 0xFFF59E0B;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF212121),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(AppStrings.addCategory),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    hintText: 'Nama kategori',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Tipe',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                    DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
                    DropdownMenuItem(value: 'transfer', child: Text('Transfer')),
                  ],
                  onChanged: (value) => setDialogState(() => selectedType = value!),
                ),
                const SizedBox(height: 16),
                // Icon Selector
                Text(
                  'Icon',
                  style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final result = await showDialog<int>(
                      context: context,
                      builder: (context) => IconPickerDialog(initialIcon: selectedIcon),
                    );
                    if (result != null) {
                      setDialogState(() => selectedIcon = result);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF212121),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF353535)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Color(selectedColor).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            IconData(selectedIcon, fontFamily: 'MaterialIcons'),
                            color: Color(selectedColor),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('Pilih Icon'),
                        const Spacer(),
                        Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Color Selector
                Text(
                  'Warna',
                  style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final result = await showDialog<int>(
                      context: context,
                      builder: (context) => ColorPickerDialog(initialColor: selectedColor),
                    );
                    if (result != null) {
                      setDialogState(() => selectedColor = result);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF212121),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF353535)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Color(selectedColor),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x3DFFFFFF), width: 2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('Pilih Warna'),
                        const Spacer(),
                        Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
            ),
            TextButton(
              onPressed: () async {
                if (nameController.text.isNotEmpty) {
                  await DatabaseService.addCategory(
                    nameController.text,
                    selectedIcon,
                    selectedColor,
                    selectedType,
                  );
                  _loadCategories();
                  Navigator.pop(context);
                }
              },
              child: Text(AppStrings.save, style: TextStyle(color: Color(0xFFAFCBEE))),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCategoryDialog(Map<String, dynamic> category) {
    final nameController = TextEditingController(text: category['name']);
    int selectedIcon = category['icon'];
    int selectedColor = category['color'];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF212121),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(AppStrings.editCategory),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    hintText: 'Nama kategori',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                // Icon Selector
                Text(
                  'Icon',
                  style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final result = await showDialog<int>(
                      context: dialogContext,
                      builder: (context) => IconPickerDialog(initialIcon: selectedIcon),
                    );
                    if (result != null) {
                      setDialogState(() => selectedIcon = result);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF212121),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF353535)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Color(selectedColor).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            IconData(selectedIcon, fontFamily: 'MaterialIcons'),
                            color: Color(selectedColor),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('Pilih Icon'),
                        const Spacer(),
                        Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Color Selector
                Text(
                  'Warna',
                  style: TextStyle(color: const Color(0xFFB9B9B9), fontSize: 14),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final result = await showDialog<int>(
                      context: dialogContext,
                      builder: (context) => ColorPickerDialog(initialColor: selectedColor),
                    );
                    if (result != null) {
                      setDialogState(() => selectedColor = result);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF212121),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF353535)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Color(selectedColor),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x3DFFFFFF), width: 2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text('Pilih Warna'),
                        const Spacer(),
                        Icon(Icons.arrow_forward_ios, size: 16, color: const Color(0xFFB9B9B9)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
            ),
            TextButton(
              onPressed: () async {
                if (nameController.text.isNotEmpty) {
                  await DatabaseService.updateCategory(
                    category['id'],
                    {
                      'name': nameController.text,
                      'icon': selectedIcon,
                      'color': selectedColor,
                    },
                  );
                  if (mounted) {
                    _loadCategories();
                  }
                  Navigator.pop(dialogContext);
                }
              },
              child: Text(AppStrings.save, style: TextStyle(color: Color(0xFFAFCBEE))),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(Map<String, dynamic> category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(AppStrings.deleteCategory),
        content: Text('Apakah kamu yakin ingin menghapus kategori "${category['name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.cancel, style: TextStyle(color: const Color(0xFFB9B9B9))),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseService.deleteCategory(category['id']);
              _loadCategories();
              Navigator.pop(context);
            },
            child: Text(AppStrings.delete, style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }
}
