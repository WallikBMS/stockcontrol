import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  bool loading = true;
  String? error;

  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> balances = [];
  List<Map<String, dynamic>> warehouses = [];

  final client = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final p = await client
          .from('products')
          .select('id,name,sku,unit,barcode')
          .order('name')
          .limit(300);

      final b = await client
          .from('stock_balances')
          .select(
            'id,product_id,warehouse_id,quantity,min_quantity,products(name,sku,unit),warehouses(name)',
          )
          .limit(500);

      final w = await client.from('warehouses').select('id,name').order('name');

      if (!mounted) return;

      setState(() {
        products = List<Map<String, dynamic>>.from(p);
        balances = List<Map<String, dynamic>>.from(b);
        warehouses = List<Map<String, dynamic>>.from(w);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> operation() async {
    if (warehouses.isEmpty || products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала добавьте склады и товары в Supabase'),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final form = GlobalKey<FormState>();

    String type = 'receipt';
    String productId = products.first['id'].toString();
    String warehouseId = warehouses.first['id'].toString();

    final qty = TextEditingController(text: '1');
    final reason = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Складская операция'),
          content: StatefulBuilder(
            builder: (ctx, setD) {
              return SizedBox(
                width: 420,
                child: Form(
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: type,
                        decoration: const InputDecoration(
                          labelText: 'Тип операции',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'receipt',
                            child: Text('Поступление'),
                          ),
                          DropdownMenuItem(
                            value: 'issue',
                            child: Text('Выдача'),
                          ),
                          DropdownMenuItem(
                            value: 'writeoff',
                            child: Text('Списание'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setD(() => type = v);
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: productId,
                        decoration: const InputDecoration(
                          labelText: 'Товар',
                        ),
                        items: products.map((p) {
                          return DropdownMenuItem(
                            value: p['id'].toString(),
                            child: Text(
                              p['name'].toString(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setD(() => productId = v);
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: warehouseId,
                        decoration: const InputDecoration(
                          labelText: 'Склад',
                        ),
                        items: warehouses.map((w) {
                          return DropdownMenuItem(
                            value: w['id'].toString(),
                            child: Text(w['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setD(() => warehouseId = v);
                          }
                        },
                      ),
                      TextFormField(
                        controller: qty,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Количество',
                        ),
                        validator: (v) {
                          final number = double.tryParse(v ?? '');

                          if (number == null || number <= 0) {
                            return 'Введите число больше нуля';
                          }

                          return null;
                        },
                      ),
                      TextField(
                        controller: reason,
                        decoration: const InputDecoration(
                          labelText: 'Основание / комментарий',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;

                try {
                  await client.rpc(
                    'apply_stock_movement',
                    params: {
                      'p_product_id': productId,
                      'p_warehouse_id': warehouseId,
                      'p_type': type,
                      'p_quantity': double.parse(qty.text),
                      'p_reason': reason.text,
                      'p_operation_id':
                          DateTime.now().microsecondsSinceEpoch.toString(),
                    },
                  );

                  if (!mounted || !dialogContext.mounted) return;

                  Navigator.pop(dialogContext);

                  await load();
                } catch (e) {
                  if (!mounted) return;

                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Операция не выполнена: $e'),
                    ),
                  );
                }
              },
              child: const Text('Провести'),
            ),
          ],
        );
      },
    );

    qty.dispose();
    reason.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 760;

    final titles = ['Обзор', 'Товары', 'Остатки'];

    return Scaffold(
      appBar: AppBar(
        title: Text('StockControl • ${titles[tab]}'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Выйти',
            onPressed: () async {
              final navigator = Navigator.of(context);

              await client.auth.signOut();

              if (!mounted) return;

              navigator.pop();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: operation,
        icon: const Icon(Icons.add),
        label: const Text('Операция'),
      ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: tab,
              onDestinationSelected: (v) {
                setState(() => tab = v);
              },
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard),
                  label: Text('Обзор'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.inventory),
                  label: Text('Товары'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.warehouse),
                  label: Text('Остатки'),
                ),
              ],
            ),
          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text('Ошибка загрузки: $error'),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            if (tab == 0) ...[
                              LayoutBuilder(
                                builder: (c, cons) {
                                  final n = cons.maxWidth > 850
                                      ? 4
                                      : cons.maxWidth > 500
                                          ? 2
                                          : 1;

                                  return GridView.count(
                                    crossAxisCount: n,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    childAspectRatio: 2.4,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    children: [
                                      metric(
                                        'Товары',
                                        products.length.toString(),
                                        Icons.inventory_2,
                                      ),
                                      metric(
                                        'Складов',
                                        warehouses.length.toString(),
                                        Icons.warehouse,
                                      ),
                                      metric(
                                        'Дефицит',
                                        balances
                                            .where(
                                              (b) =>
                                                  (b['quantity'] as num) <
                                                  (b['min_quantity'] as num),
                                            )
                                            .length
                                            .toString(),
                                        Icons.warning_amber,
                                      ),
                                      metric(
                                        'Нет в наличии',
                                        balances
                                            .where(
                                              (b) =>
                                                  (b['quantity'] as num) == 0,
                                            )
                                            .length
                                            .toString(),
                                        Icons.remove_shopping_cart,
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Состояние остатков',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      SizedBox(
                                        height: 180,
                                        child: BarChart(
                                          BarChartData(
                                            barGroups: List.generate(
                                              7,
                                              (i) => BarChartGroupData(
                                                x: i,
                                                barRods: [
                                                  BarChartRodData(
                                                    toY: balances.length *
                                                        (i + 1) /
                                                        7,
                                                    width: 14,
                                                    borderRadius:
                                                        const BorderRadius.all(
                                                      Radius.circular(3),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            titlesData: const FlTitlesData(
                                              show: false,
                                            ),
                                            borderData: FlBorderData(
                                              show: false,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Недавние остатки',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              ...balances.take(8).map(balanceTile),
                            ] else if (tab == 1) ...[
                              const TextField(
                                decoration: InputDecoration(
                                  prefixIcon: Icon(Icons.search),
                                  hintText: 'Поиск товаров',
                                ),
                              ),
                              ...products.map(
                                (p) => ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(Icons.inventory_2),
                                  ),
                                  title: Text(p['name'].toString()),
                                  subtitle: Text(
                                    'Артикул: ${p['sku']} • ${p['unit']}',
                                  ),
                                ),
                              ),
                            ] else ...[
                              ...balances.map(balanceTile),
                            ],
                          ],
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (v) {
                setState(() => tab = v);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard),
                  label: 'Обзор',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory),
                  label: 'Товары',
                ),
                NavigationDestination(
                  icon: Icon(Icons.warehouse),
                  label: 'Остатки',
                ),
              ],
            ),
    );
  }

  Widget metric(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              icon,
              size: 30,
              color: const Color(0xFF2DD4BF),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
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

  Widget balanceTile(Map<String, dynamic> b) {
    final p = b['products'] as Map?;
    final w = b['warehouses'] as Map?;

    return Card(
      child: ListTile(
        leading: const Icon(Icons.inventory_2_outlined),
        title: Text((p?['name'] ?? 'Товар').toString()),
        subtitle: Text((w?['name'] ?? 'Склад').toString()),
        trailing: Text(
          '${b['quantity']} ${p?['unit'] ?? ''}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
