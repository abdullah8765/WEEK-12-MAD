import 'package:flutter/material.dart';
import 'dart:math';

void main() {
  runApp(FastShopApp());
}

/// Order model
enum OrderStatus { Received, Preparing, Ready, Delivered }

class OrderItem {
  final String name;
  int qty;
  OrderItem({required this.name, this.qty = 1});
}

class Order {
  final String id;
  final List<OrderItem> items;
  String note;
  OrderStatus status;
  DateTime createdAt;

  Order({
    required this.id,
    required this.items,
    this.note = '',
    this.status = OrderStatus.Received,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  int get totalItems => items.fold(0, (s, it) => s + it.qty);
}

/// App base
class FastShopApp extends StatefulWidget {
  @override
  State<FastShopApp> createState() => _FastShopAppState();
}

class _FastShopAppState extends State<FastShopApp> {
  final List<Order> _orders = [];

  /// NEW MENU — THODA CHANGE
  final List<String> _menu = [
    'Shirt',
    'Pants',
    'Cap',
    'Shoes',
    'Socks',
    'Wallet',
  ];

  String _generateOrderId() {
    final rnd = Random().nextInt(9000) + 1000;
    return 'FS${rnd.toString()}'; // FS = FastShop
  }

  void _addOrder(List<OrderItem> items, String note) {
    final id = _generateOrderId();
    final order = Order(id: id, items: items, note: note);
    setState(() => _orders.insert(0, order));
  }

  Order? _findOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id.toLowerCase() == id.toLowerCase());
    } catch (e) {
      return null;
    }
  }

  void _advanceStatus(String id) {
    final order = _findOrderById(id);
    if (order == null) return;

    setState(() {
      if (order.status == OrderStatus.Received) order.status = OrderStatus.Preparing;
      else if (order.status == OrderStatus.Preparing) order.status = OrderStatus.Ready;
      else if (order.status == OrderStatus.Ready) order.status = OrderStatus.Delivered;
    });
  }

  bool _cancelOrder(String id) {
    final order = _findOrderById(id);
    if (order == null) return false;

    if (order.status == OrderStatus.Received) {
      setState(() => _orders.remove(order));
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FastShop Demo',
      theme: ThemeData(primarySwatch: Colors.green),
      home: HomeScreen(
        orders: _orders,
        menu: _menu,
        addOrder: _addOrder,
        advanceStatus: _advanceStatus,
        findOrder: _findOrderById,
        cancelOrder: _cancelOrder,
      ),
    );
  }
}

/// HOME SCREEN
class HomeScreen extends StatelessWidget {
  final List<Order> orders;
  final List<String> menu;
  final void Function(List<OrderItem>, String) addOrder;
  final void Function(String) advanceStatus;
  final Order? Function(String) findOrder;
  final bool Function(String) cancelOrder;

  HomeScreen({
    required this.orders,
    required this.menu,
    required this.addOrder,
    required this.advanceStatus,
    required this.findOrder,
    required this.cancelOrder,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FastShop — Demo'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ModeCard(
              icon: Icons.store,
              title: 'Shop Staff',
              subtitle: 'Create customer orders',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StaffScreen(
                      menu: menu,
                      orders: orders,
                      addOrder: addOrder,
                      advanceStatus: advanceStatus,
                      cancelOrder: cancelOrder,
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 12),
            ModeCard(
              icon: Icons.search,
              title: 'Customer',
              subtitle: 'Track your order',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerScreen(findOrder: findOrder),
                  ),
                );
              },
            ),
            Spacer(),
            Text(
              'Tip: Staff mode se order banao phir Customer mode se ID check karo.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1.5,
      child: ListTile(
        leading: Icon(icon, size: 36, color: Colors.green),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: Icon(Icons.arrow_forward_ios),
        onTap: onTap,
      ),
    );
  }
}

/// STAFF SCREEN (same logic)
class StaffScreen extends StatefulWidget {
  final List<String> menu;
  final List<Order> orders;
  final void Function(List<OrderItem>, String) addOrder;
  final void Function(String) advanceStatus;
  final bool Function(String) cancelOrder;

  StaffScreen({
    required this.menu,
    required this.orders,
    required this.addOrder,
    required this.advanceStatus,
    required this.cancelOrder,
  });

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  List<OrderItem> currentItems = [];
  final TextEditingController noteCtrl = TextEditingController();

  void _addMenuItem(String name) {
    final found = currentItems.indexWhere((it) => it.name == name);
    setState(() {
      if (found >= 0) currentItems[found].qty++;
      else currentItems.add(OrderItem(name: name, qty: 1));
    });
  }

  void _changeQty(OrderItem item, int delta) {
    setState(() {
      final idx = currentItems.indexOf(item);
      if (idx < 0) return;

      final q = currentItems[idx].qty + delta;
      if (q <= 0) currentItems.removeAt(idx);
      else currentItems[idx].qty = q;
    });
  }

  void _confirm() {
    if (currentItems.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Add something first.')));
      return;
    }

    widget.addOrder(
      currentItems.map((e) => OrderItem(name: e.name, qty: e.qty)).toList(),
      noteCtrl.text.trim(),
    );

    setState(() {
      currentItems.clear();
      noteCtrl.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Order created')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Staff — Create Order'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Text('Quick Add Items', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: widget.menu.map((m) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ElevatedButton(
                      onPressed: () => _addMenuItem(m),
                      child: Text(m),
                    ),
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 12),

            /// CURRENT ITEMS
            Expanded(
              child: Card(
                child: currentItems.isEmpty
                    ? Center(child: Text('No items added.'))
                    : ListView(
                  children: currentItems.map((it) {
                    return ListTile(
                      title: Text(it.name),
                      subtitle: Text('Qty: ${it.qty}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              onPressed: () => _changeQty(it, -1),
                              icon: Icon(Icons.remove)),
                          IconButton(
                              onPressed: () => _changeQty(it, 1),
                              icon: Icon(Icons.add)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 8),
            ElevatedButton(onPressed: _confirm, child: Text('Confirm Order')),
          ],
        ),
      ),
    );
  }
}

/// CUSTOMER SCREEN (same logic)
class CustomerScreen extends StatefulWidget {
  final Order? Function(String) findOrder;

  CustomerScreen({required this.findOrder});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final TextEditingController idCtrl = TextEditingController();
  Order? _found;
  String _message = '';

  void _search() {
    final id = idCtrl.text.trim();
    if (id.isEmpty) {
      setState(() => _message = 'Enter Order ID.');
      return;
    }

    final o = widget.findOrder(id);
    setState(() {
      _found = o;
      _message = o == null ? 'Not found.' : '';
    });
  }

  Widget _steps(OrderStatus s) {
    final steps = [
      {'t': 'Received', 's': OrderStatus.Received},
      {'t': 'Preparing', 's': OrderStatus.Preparing},
      {'t': 'Ready', 's': OrderStatus.Ready},
      {'t': 'Delivered', 's': OrderStatus.Delivered},
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: steps.map((step) {
        final active = (step['s'] as OrderStatus).index <= s.index;
        return Column(
          children: [
            CircleAvatar(
              backgroundColor: active ? Colors.green : Colors.grey.shade300,
              child: active ? Icon(Icons.check, size: 18) : SizedBox.shrink(),
            ),
            SizedBox(height: 4),
            Text(step['t'] as String, style: TextStyle(fontSize: 12)),
          ],
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Track Order'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              controller: idCtrl,
              decoration: InputDecoration(
                labelText: 'Order ID (e.g., FS1234)',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 8),
            ElevatedButton(onPressed: _search, child: Text('Check')),

            if (_message.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(_message, style: TextStyle(color: Colors.red)),
              ),

            if (_found != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order ${_found!.id}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 6),
                      Text('Placed: ${_found!.createdAt}'),
                      SizedBox(height: 6),
                      Text('Note: ${_found!.note.isEmpty ? '—' : _found!.note}'),
                      SizedBox(height: 8),
                      Text('Items:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ..._found!.items.map((it) => Text('- ${it.name} x${it.qty}')),
                      SizedBox(height: 12),
                      _steps(_found!.status),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
