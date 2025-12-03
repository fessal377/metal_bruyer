import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.initDB();
  runApp(MetalBuyerApp());
}

class MetalBuyerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Metal Buyer',
      home: HomePage(),
    );
  }
}

// --------------------------------------------------------------
// DATABASE HELPER
// --------------------------------------------------------------
class DatabaseHelper {
  Database? _db;
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  Future<Database> get database async {
    return _db!;
  }

  Future<void> initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'metal_buyer.db');

    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE purchases (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          metal TEXT,
          weight REAL,
          price REAL,
          date TEXT
        )
      ''');
    });
  }

  Future<void> addPurchase(String metal, double weight, double price) async {
    final db = await database;
    await db.insert('purchases', {
      'metal': metal,
      'weight': weight,
      'price': price,
      'date': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getPurchases() async {
    final db = await database;
    return await db.query('purchases', orderBy: 'id DESC');
  }
}

// --------------------------------------------------------------
// HOME PAGE
// --------------------------------------------------------------
class HomePage extends StatelessWidget {
  final List<String> metals = ['Fer', 'Cuivre', 'Aluminium', 'Bronze'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Metal Buyer')), 
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Choisissez un métal', style: TextStyle(fontSize: 18)),
            SizedBox(height: 20),
            ...metals.map((m) => ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => AddPurchasePage(metal: m)));
                  },
                  child: Text(m),
                )),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => HistoryPage())),
              child: Text('Voir l’historique des achats'),
            )
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------
// ADD PURCHASE PAGE
// --------------------------------------------------------------
class AddPurchasePage extends StatefulWidget {
  final String metal;
  AddPurchasePage({required this.metal});

  @override
  _AddPurchasePageState createState() => _AddPurchasePageState();
}

class _AddPurchasePageState extends State<AddPurchasePage> {
  final weightCtrl = TextEditingController();
  final priceCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Achat - ${widget.metal}')), 
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: weightCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Poids (kg)'),
            ),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Prix total (F)'),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                double w = double.tryParse(weightCtrl.text) ?? 0;
                double p = double.tryParse(priceCtrl.text) ?? 0;
                await DatabaseHelper.instance.addPurchase(widget.metal, w, p);
                Navigator.pop(context);
              },
              child: Text('Enregistrer'),
            )
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------
// HISTORY PAGE
// --------------------------------------------------------------
class HistoryPage extends StatefulWidget {
  @override
  _HistoryPageState createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, dynamic>> purchases = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    purchases = await DatabaseHelper.instance.getPurchases();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Historique des achats')), 
      body: ListView(
        children: purchases.map((p) {
          final d = DateFormat('dd/MM/yyyy HH:mm')
              .format(DateTime.parse(p['date']));

          return Card(
            child: ListTile(
              title: Text('${p['metal']} — ${p['weight']} kg'),
              subtitle: Text('Prix: ${p['price']} F\nDate: $d'),
            ),
          );
        }).toList(),
      ),
    );
  }
}
