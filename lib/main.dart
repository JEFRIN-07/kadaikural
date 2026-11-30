import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kadaikural/services/voice_service.dart';
import 'package:kadaikural/services/api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KadaiKuralApp());
}

const Color primaryGreen = Color(0xFF123D32);
const Color lightGreen = Color(0xFFE8F2EC);
const Color gold = Color(0xFFD4AF37);
const Color background = Color(0xFFF6F8F5);

class KadaiKuralApp extends StatelessWidget {
  const KadaiKuralApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KadaiKural',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(seedColor: primaryGreen, primary: primaryGreen),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: primaryGreen,
          centerTitle: false,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class Product {
  final String id;
  String name;
  double price;
  int stock;
  int lowStockAt;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.lowStockAt = 5,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'price': price, 'stock': stock,
    'lowStockAt': lowStockAt,
  };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    name: json['name'] as String,
    price: (json['price'] as num).toDouble(),
    stock: (json['stock'] as num).toInt(),
    lowStockAt: (json['low_stock_at'] as num?)?.toInt() ?? 5,
  );
}


class _ProductEditorDialog extends StatefulWidget {
  final Product? existing;

  const _ProductEditorDialog({this.existing});

  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _thresholdController;

  @override
  void initState() {
    super.initState();
    final product = widget.existing;
    _nameController = TextEditingController(text: product?.name ?? '');
    _priceController = TextEditingController(text: product?.price.toString() ?? '');
    _stockController = TextEditingController(text: product?.stock.toString() ?? '');
    _thresholdController = TextEditingController(text: product?.lowStockAt.toString() ?? '5');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim());
    final threshold = int.tryParse(_thresholdController.text.trim()) ?? 5;

    if (name.isEmpty || price == null || price <= 0 || stock == null || stock < 0 || threshold < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid product name, price and stock.')),
      );
      return;
    }

    final product = Product(
      id: widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      price: price,
      stock: stock,
      lowStockAt: threshold,
    );

    Navigator.of(context).pop(product);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add product' : 'Edit product'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Product name'),
            ),
            TextField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Selling price (₹)'),
            ),
            TextField(
              controller: _stockController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Available stock'),
            ),
            TextField(
              controller: _thresholdController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Low stock alert at'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save product'),
        ),
      ],
    );
  }
}


class _StockEditorDialog extends StatefulWidget {
  final Product product;
  const _StockEditorDialog({required this.product});

  @override
  State<_StockEditorDialog> createState() => _StockEditorDialogState();
}

class _StockEditorDialogState extends State<_StockEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.product.stock.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid stock quantity.')),
      );
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Update ${widget.product.name} stock'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'New stock quantity'),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _submit, child: const Text('Update')),
        ],
      );
}

class _ManualSaleDialog extends StatefulWidget {
  final List<Product> products;
  const _ManualSaleDialog({required this.products});

  @override
  State<_ManualSaleDialog> createState() => _ManualSaleDialogState();
}

class _ManualSaleDialogState extends State<_ManualSaleDialog> {
  late final TextEditingController _productController;
  late final TextEditingController _quantityController;
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _productController = TextEditingController();
    _quantityController = TextEditingController(text: '1');
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _productController.dispose();
    _quantityController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Product? _findProduct(String value) {
    final query = value.toLowerCase().trim();
    if (query.isEmpty) return null;
    for (final product in widget.products) {
      if (product.name.toLowerCase().trim() == query) return product;
    }
    return null;
  }

  void _updateAmount() {
    final product = _findProduct(_productController.text);
    final quantity = int.tryParse(_quantityController.text.trim());
    if (product != null && quantity != null && quantity > 0) {
      _amountController.text = (product.price * quantity).toStringAsFixed(2);
    }
  }

  void _submit() {
    final product = _productController.text.trim();
    final quantity = int.tryParse(_quantityController.text.trim());
    final amount = double.tryParse(_amountController.text.trim());
    if (product.isEmpty || quantity == null || quantity <= 0 ||
        amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid sale details.')),
      );
      return;
    }
    Navigator.of(context).pop(SaleRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      product: product,
      quantity: quantity,
      amount: amount,
      createdAt: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Record a sale'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _productController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Product name'),
                onChanged: (_) => _updateAmount(),
              ),
              TextField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
                onChanged: (_) => _updateAmount(),
              ),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Total amount (₹)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _submit, child: const Text('Continue')),
        ],
      );
}

class _ShopNameDialog extends StatefulWidget {
  final String initialName;
  const _ShopNameDialog({required this.initialName});

  @override
  State<_ShopNameDialog> createState() => _ShopNameDialogState();
}

class _ShopNameDialogState extends State<_ShopNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop name cannot be empty.')),
      );
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Shop details'),
        content: TextField(
          controller: _controller,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Shop name'),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _submit, child: const Text('Save')),
        ],
      );
}

class SaleRecord {
  final String id;
  final String product;
  final int quantity;
  final double amount;
  final DateTime createdAt;

  const SaleRecord({
    required this.id,
    required this.product,
    required this.quantity,
    required this.amount,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'product': product, 'quantity': quantity,
    'amount': amount, 'createdAt': createdAt.toIso8601String(),
  };

  factory SaleRecord.fromJson(Map<String, dynamic> json) => SaleRecord(
    id: json['id'] as String,
    product: json['product'] as String,
    quantity: (json['quantity'] as num).toInt(),
    amount: (json['amount'] as num).toDouble(),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );

  factory SaleRecord.fromApiJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    final productNames = items
        .map((item) => item['product_name']?.toString() ?? 'Unknown product')
        .toSet()
        .join(', ');

    final quantity = items.fold<int>(
      0,
      (total, item) => total + ((item['quantity'] as num?)?.toInt() ?? 0),
    );

    final amount = (json['total_amount'] as num?)?.toDouble() ?? 0.0;
    final createdAt = DateTime.tryParse(
          json['created_at']?.toString() ?? '',
        )?.toLocal() ??
        DateTime.now();

    return SaleRecord(
      id: json['id'].toString(),
      product: productNames.isEmpty ? 'Sale' : productNames,
      quantity: quantity,
      amount: amount,
      createdAt: createdAt,
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _productsKey = 'kadaikural_products_v2';
  static const _salesKey = 'kadaikural_sales_v2';
  static const _shopNameKey = 'kadaikural_shop_name_v1';
  static const _localeKey = 'kadaikural_locale_v1';

  final VoiceService _voiceService = VoiceService();
  final List<Product> _products = [];
  final List<SaleRecord> _sales = [];

  bool _loading = true;
  double? _serverTodaySales;
  int? _serverTodayTransactions;
  bool _voiceReady = false;
  bool _isListening = false;
  bool _niraEnabled = false;
  bool _handlingWakeCommand = false;
  bool _isInitializing = true;
  String _voiceStatus = 'Preparing NIRA...';
  String _recognizedText = '';
  String _selectedLocale = 'en_IN';
  List<String> _availableLocales = [];
  String _shopName = 'My Shop';
  int _tab = 0;
  String? _pendingProduct;
  double? _pendingAmount;
  bool _awaitingQuantity = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _initializeVoice();
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load the current inventory from FastAPI, which reads from Supabase.
      final productsJson = await ApiService.getProducts();
      final products = productsJson
          .map((item) => Product.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();

      // Today's totals come from FastAPI/Supabase. Keep local sales as a fallback
      // and for the recent-transactions preview until history API is available.
      Map<String, dynamic>? todayReport;
      try {
        todayReport = await ApiService.getTodayReport();
      } catch (_) {
        // Use local figures if the report endpoint is temporarily unavailable.
      }

      List<SaleRecord> sales;
      try {
        // Prefer authoritative transaction history from FastAPI/Supabase.
        final salesJson = await ApiService.getSales();
        sales = salesJson
            .map((item) => SaleRecord.fromApiJson(
                  Map<String, dynamic>.from(item as Map),
                ))
            .toList();
      } catch (_) {
        // Fall back to locally saved sales if the history API is unavailable.
        final salesRaw = prefs.getString(_salesKey);
        sales = salesRaw == null
            ? <SaleRecord>[]
            : (jsonDecode(salesRaw) as List)
                .map((e) => SaleRecord.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ))
                .toList();
      }

      if (!mounted) return;
      setState(() {
        _products
          ..clear()
          ..addAll(products);
        _sales
          ..clear()
          ..addAll(sales);
        _serverTodaySales = (todayReport?['total_sales'] as num?)?.toDouble();
        _serverTodayTransactions = (todayReport?['transaction_count'] as num?)?.toInt();
        _shopName = prefs.getString(_shopNameKey) ?? 'My Shop';
        _selectedLocale = prefs.getString(_localeKey) ?? 'en_IN';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('Could not connect to shop server: $e');
    }
  }

  Future<void> _saveProducts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_productsKey, jsonEncode(_products.map((p) => p.toJson()).toList()));
  }

  Future<void> _saveSales() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_salesKey, jsonEncode(_sales.map((s) => s.toJson()).toList()));
  }

  Future<void> _initializeVoice() async {
    try {
      final ready = await _voiceService.initialize();
      final locales = await _voiceService.getAvailableLanguages();
      if (!mounted) return;
      final ids = locales.map((e) => e.localeId).toList();
      final saved = _selectedLocale;
      final selected = ids.contains(saved)
          ? saved
          : ids.contains('ta_IN')
              ? 'ta_IN'
              : ids.contains('en_IN')
                  ? 'en_IN'
                  : (ids.isNotEmpty ? ids.first : 'en_IN');
      setState(() {
        _voiceReady = ready;
        _availableLocales = ids;
        _selectedLocale = selected;
        _isInitializing = false;
        _voiceStatus = ready ? 'NIRA is ready!' : 'Speech recognition unavailable';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _voiceStatus = 'Could not initialize voice';
      });
    }
  }

  // Enable or disable foreground wake-word mode.
  Future<void> _toggleNiraWakeWord() async {
    if (_niraEnabled) {
      await _voiceService.stopListening();
      if (!mounted) return;
      setState(() {
        _niraEnabled = false;
        _isListening = false;
        _voiceStatus = 'NIRA standby is off';
      });
      return;
    }

    if (_isInitializing) return;
    if (!_voiceReady) {
      await _initializeVoice();
      if (!_voiceReady) {
        _showMessage('Voice recognition is not available. Check microphone permission.');
        return;
      }
    }

    setState(() {
      _niraEnabled = true;
      _recognizedText = '';
      _voiceStatus = 'Say “Hey Nira” to wake me';
    });

    final started = await _voiceService.startWakeWordListening(
      localeId: _selectedLocale,
      onWakeWordDetected: _handleNiraWakeWord,
    );

    if (!started && mounted) {
      setState(() {
        _niraEnabled = false;
        _voiceStatus = 'Could not start wake-word listening';
      });
      _showMessage('Could not start NIRA standby. Please check microphone permission.');
    }
  }

  Future<void> _handleNiraWakeWord() async {
    if (!mounted || !_niraEnabled || _handlingWakeCommand) return;
    _handlingWakeCommand = true;

    setState(() {
      _recognizedText = 'Hey Nira';
      _voiceStatus = 'NIRA activated. Speak your command...';
    });

    final isTamil = _selectedLocale.toLowerCase().startsWith('ta');
    await _voiceService.speak(
      isTamil ? 'வணக்கம்! சொல்லுங்கள், நான் கேட்கிறேன்.' : 'Hello! I am listening. How can I help you?',
      language: isTamil ? 'ta-IN' : 'en-IN',
    );

    if (!mounted || !_niraEnabled) {
      _handlingWakeCommand = false;
      return;
    }

    setState(() {
      _isListening = true;
      _voiceStatus = 'NIRA is listening for your command...';
    });

    try {
      await _voiceService.startListening(
        localeId: _selectedLocale,
        onResult: (text, isFinal) async {
          if (!mounted || !_niraEnabled) return;
          setState(() {
            _recognizedText = text;
            _isListening = !isFinal;
            _voiceStatus = isFinal ? 'NIRA is processing your command...' : 'Listening...';
          });

          if (isFinal) {
            if (text.trim().isNotEmpty) {
              await _handleRecognizedSpeech(text);
            } else if (mounted) {
              setState(() => _voiceStatus = 'I did not hear a command. Say Hey Nira to try again.');
            }
            _handlingWakeCommand = false;
            await _resumeNiraWakeWord();
          }
        },
      );
    } catch (e) {
      _handlingWakeCommand = false;
      if (mounted) {
        setState(() {
          _isListening = false;
          _voiceStatus = 'Could not hear the command. Say Hey Nira again.';
        });
        await _resumeNiraWakeWord();
      }
    }
  }

  Future<void> _resumeNiraWakeWord() async {
    if (!mounted || !_niraEnabled || _handlingWakeCommand) return;
    setState(() {
      _isListening = false;
      if (_voiceStatus != 'Sale recorded successfully!') {
        _voiceStatus = 'NIRA is standing by. Say “Hey Nira”.';
      }
    });
    await _voiceService.startWakeWordListening(
      localeId: _selectedLocale,
      onWakeWordDetected: _handleNiraWakeWord,
    );
  }

  Future<void> _toggleMicrophone() async {
    if (_niraEnabled) {
      await _voiceService.stopListening();
      if (mounted) setState(() => _niraEnabled = false);
    }
    if (_isInitializing) return;
    if (!_voiceReady) {
      await _initializeVoice();
      if (!_voiceReady) {
        _showMessage('Voice recognition is not available. Check microphone permission.');
        return;
      }
    }
    if (_isListening) {
      await _voiceService.stopListening();
    if (mounted) {
  setState(() {
    _isListening = false;
    _voiceStatus = 'Listening stopped';
  });
 }
      return;
    }
    setState(() {
      _recognizedText = '';
      _isListening = true;
      _voiceStatus = 'NIRA is listening...';
    });
    try {
      await _voiceService.startListening(
        localeId: _selectedLocale,
        onResult: (text, isFinal) {
          if (!mounted) return;
          setState(() {
            _recognizedText = text;
            _voiceStatus = isFinal ? 'Speech captured!' : 'Listening...';
            if (isFinal) _isListening = false;
          });
          if (isFinal && text.trim().isNotEmpty) _handleRecognizedSpeech(text);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _voiceStatus = 'Could not start microphone';
      });
      _showMessage('Microphone error: $e');
    }
  }

  int? _parseQuantity(String text) {
    final value = text.toLowerCase().trim().replaceAll('.', '');
    const words = <String, int>{
      'one': 1, 'won': 1, 'a': 1, 'an': 1, 'oru': 1, 'onnu': 1,
      'ஒன்று': 1, 'ஒரு': 1, 'ஒண்ணு': 1,
      'two': 2, 'to': 2, 'too': 2, 'rendu': 2, 'irandu': 2, 'ரெண்டு': 2, 'இரண்டு': 2,
      'three': 3, 'moonu': 3, 'moonru': 3, 'மூன்று': 3, 'மூணு': 3,
      'four': 4, 'for': 4, 'naalu': 4, 'நான்கு': 4, 'நாலு': 4,
      'five': 5, 'anju': 5, 'ainthu': 5, 'ஐந்து': 5, 'அஞ்சு': 5,
      'six': 6, 'aaru': 6, 'ஆறு': 6,
      'seven': 7, 'ezhu': 7, 'ஏழு': 7,
      'eight': 8, 'ate': 8, 'ettu': 8, 'எட்டு': 8,
      'nine': 9, 'onpathu': 9, 'ஒன்பது': 9,
      'ten': 10, 'pathu': 10, 'பத்து': 10,
    };
    final numeric = int.tryParse(value);
    return numeric ?? words[value];
  }

  SaleRecord? _parseSaleCommand(String text) {
    var phrase = text
        .toLowerCase()
        .replaceAll(',', ' ')
        .replaceAll(RegExp(r'[.!?,]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (phrase.isEmpty) return null;

    // Remove common English, Tanglish and Tamil sale-command words.
    phrase = phrase.replaceAll(
      RegExp(r'^(?:hey\s+)?(?:nira\s+)?(?:please\s+)?(?:sell|sold|sale|record)\s+', caseSensitive: false),
      '',
    );
    phrase = phrase.replaceAll(
      RegExp(r'(?:\s+(?:please|sell|sold|sale|record|pannu|pannunga|panunga|vithu|vithudu|virpanai|seyyu|sei|kudu|கொடு|கொடுங்கள்|விற்று|விற்றேன்|விற்பனை|செய்|செய்யுங்கள்|விடு))+$', caseSensitive: false),
      '',
    ).trim();

    // Quantity may be spoken before or after the product name.
    final quantityWords = r'(?:one|won|a|an|two|to|too|three|four|for|five|six|seven|eight|ate|nine|ten|oru|onnu|rendu|irandu|moonu|moonru|naalu|anju|ainthu|aaru|ezhu|ettu|onpathu|pathu|ஒன்று|ஒரு|ஒண்ணு|ரெண்டு|இரண்டு|மூன்று|மூணு|நான்கு|நாலு|ஐந்து|அஞ்சு|ஆறு|ஏழு|எட்டு|ஒன்பது|பத்து|\d+)';
    int? quantity;
    final leadingQuantity = RegExp('^($quantityWords)\\s+').firstMatch(phrase);
    if (leadingQuantity != null) {
      quantity = _parseQuantity(leadingQuantity.group(1)!);
      phrase = phrase.substring(leadingQuantity.end).trim();
    } else {
      final trailingQuantity = RegExp(r'\s+(' + quantityWords + r')$').firstMatch(phrase);
      if (trailingQuantity != null) {
        quantity = _parseQuantity(trailingQuantity.group(1)!);
        phrase = phrase.substring(0, trailingQuantity.start).trim();
      }
    }
    if (quantity == null || quantity <= 0 || phrase.isEmpty) return null;

    // Remove optional spoken-price tails; the inventory price remains authoritative.
    phrase = phrase.replaceFirst(
      RegExp(r'\s+(?:for\s+)?(?:₹\s*|rs\.?\s*|rupees?\s*)?\d+(?:\.\d{1,2})?(?:\s*(?:rupees?|rs\.?))?$', caseSensitive: false),
      '',
    ).trim();

    String normalize(String value) => value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u0B80-\u0BFF]'), '');

    const tamilProductWords = <String, String>{
      'orange': 'ஆரஞ்சு',
      'juice': 'ஜூஸ்',
      'mango': 'மாம்பழம்',
      'apple': 'ஆப்பிள்',
      'water': 'தண்ணீர்',
      'milk': 'பால்',
    };
    String tamilAlias(String name) => name
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((word) => tamilProductWords[word] ?? word)
        .join('');

    final spoken = normalize(phrase);
    final candidates = <dynamic>[];
    for (final product in _products) {
      final englishName = normalize(product.name);
      final tamilName = normalize(tamilAlias(product.name));
      if (spoken == englishName || spoken == tamilName ||
          (englishName.length >= 3 && spoken.contains(englishName)) ||
          (tamilName.length >= 3 && spoken.contains(tamilName))) {
        candidates.add(product);
      }
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => normalize(b.name).length.compareTo(normalize(a.name).length));
    final product = candidates.first;

    return SaleRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      product: product.name,
      quantity: quantity,
      amount: product.price * quantity,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _handleRecognizedSpeech(String text) async {
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _voiceStatus = 'NIRA is understanding...';
    });
    if (_awaitingQuantity) {
      final qty = _parseQuantity(text);
      if (qty == null || qty <= 0 || _pendingProduct == null || _pendingAmount == null) {
        await _voiceService.speak('Sorry, I could not understand the quantity. Please say a number.');
        if (mounted) setState(() => _voiceStatus = 'Please say the quantity again');
        return;
      }
      final sale = SaleRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        product: _pendingProduct!,
        quantity: qty,
        amount: _pendingAmount!,
        createdAt: DateTime.now(),
      );
      _awaitingQuantity = false;
      _pendingProduct = null;
      _pendingAmount = null;
      await _confirmSale(sale);
      return;
    }
    final sale = _parseSaleCommand(text);
    if (sale != null) {
      await _confirmSale(sale);
      return;
    }
    if (_pendingProduct != null && _pendingAmount != null) {
      _awaitingQuantity = true;
      await _voiceService.speak('How many ${_pendingProduct!} did you sell?');
      if (mounted) setState(() => _voiceStatus = 'Tap the microphone and say the quantity');
      return;
    }
    final tamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(text);
    await _voiceService.speak(tamil ? 'வணக்கம்! நீங்கள் சொன்னது: $text' : 'Vanakkam! I heard: $text',
        language: tamil ? 'ta-IN' : 'en-IN');
    if (mounted) setState(() => _voiceStatus = 'NIRA is ready!');
  }

  Future<void> _confirmSale(SaleRecord sale) async {
    final product = _findProduct(sale.product);
    if (product == null) {
      _showMessage('Product "${sale.product}" was not found in your inventory.');
      return;
    }
    if (product.stock < sale.quantity) {
      _showMessage('Not enough stock for ${product.name}. Available: ${product.stock}');
      return;
    }

    // The backend calculates the sale using the product's saved selling price.
    final expectedAmount = product.price * sale.quantity;
    await _voiceService.speak(
      'You sold ${sale.quantity} ${product.name} for ${expectedAmount.toStringAsFixed(0)} rupees. Should I record this sale?');
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm sale'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Product: ${product.name}'),
          Text('Quantity: ${sale.quantity}'),
          Text('Amount: ₹${expectedAmount.toStringAsFixed(2)}'),
          const SizedBox(height: 12),
          const Text('Should NIRA record this sale?'),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm sale')),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _voiceStatus = 'Sale cancelled');
      await _voiceService.speak('Okay, sale cancelled.');
      return;
    }

    try {
      // The backend records the sale and reduces inventory in one operation.
      // Do not decrement product.stock locally; that would reduce it twice.
      final response = await ApiService.createSale(
        productId: product.id,
        quantity: sale.quantity,
      );

      final serverAmount = response['total_amount'] ??
          response['total'] ??
          response['amount'];
      final recordedSale = SaleRecord(
        id: (response['sale_id'] ?? response['id'] ?? sale.id).toString(),
        product: product.name,
        quantity: sale.quantity,
        amount: serverAmount is num
            ? serverAmount.toDouble()
            : (double.tryParse(serverAmount?.toString() ?? '') ?? expectedAmount),
        createdAt: DateTime.now(),
      );

      // Refresh inventory from the backend after the sale has been accepted.
      List<Product>? refreshedProducts;
      try {
        final productsJson = await ApiService.getProducts();
        refreshedProducts = productsJson
            .map((item) => Product.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ))
            .toList();
      } catch (_) {
        // The sale is already saved remotely. Keep the confirmed transaction
        // visible and let the user refresh inventory if the refresh fails.
      }

      List<SaleRecord>? refreshedSales;
      try {
        final salesJson = await ApiService.getSales();
        refreshedSales = salesJson
            .map((item) => SaleRecord.fromApiJson(
                  Map<String, dynamic>.from(item as Map),
                ))
            .toList();
      } catch (_) {
        // Keep the newly confirmed sale visible if history refresh fails.
      }

      if (!mounted) return;
      setState(() {
        if (refreshedSales != null) {
          _sales
            ..clear()
            ..addAll(refreshedSales);
        } else {
          _sales.insert(0, recordedSale);
        }
        if (refreshedProducts != null) {
          _products
            ..clear()
            ..addAll(refreshedProducts);
        }
        _voiceStatus = 'Sale recorded successfully!';
      });
      await _saveSales();

      // Refresh authoritative dashboard totals after the successful sale.
      try {
        final report = await ApiService.getTodayReport();
        if (mounted) {
          setState(() {
            _serverTodaySales = (report['total_sales'] as num?)?.toDouble();
            _serverTodayTransactions = (report['transaction_count'] as num?)?.toInt();
          });
        }
      } catch (_) {
        // Keep the last known server totals; local sale remains visible.
      }

      if (refreshedProducts == null) {
        _showMessage('Sale saved, but inventory could not refresh. Pull down to retry.');
      } else {
        _showMessage('Sale recorded and inventory updated successfully.');
      }
      await _voiceService.speak('Sale recorded successfully. Thank you!');
    } catch (e) {
      if (!mounted) return;
      setState(() => _voiceStatus = 'Could not record sale');
      _showMessage('Could not record sale on server: $e');
    }
  }

  Product? _findProduct(String name) {
    final query = name.toLowerCase().trim();
    String normalize(String value) =>
        value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '').replaceFirst(RegExp(r's$'), '');
    final normalizedQuery = normalize(query);
    for (final p in _products) {
      final n = p.name.toLowerCase();
      final normalizedName = normalize(n);
      if (n == query || n.contains(query) || query.contains(n) ||
          normalizedName == normalizedQuery ||
          normalizedName.contains(normalizedQuery) ||
          normalizedQuery.contains(normalizedName)) {
  return p;
}
    }
    return null;
  }

  double get _todaySales {
    if (_serverTodaySales != null) return _serverTodaySales!;
    final now = DateTime.now();
    return _sales.where((s) => _sameDay(s.createdAt, now)).fold(0, (sum, s) => sum + s.amount);
  }

  int get _todayTransactions => _serverTodayTransactions ??
      _sales.where((s) => _sameDay(s.createdAt, DateTime.now())).length;
  int get _lowStockCount => _products.where((p) => p.stock <= p.lowStockAt).length;
  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changeLocale(String? value) async {
    if (value == null || _isListening || _niraEnabled) return;
    setState(() => _selectedLocale = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, value);
  }

  Future<void> _addOrEditProduct({Product? existing}) async {
    // The dialog owns its controllers and disposes them after its route is removed.
    // This avoids disposing TextEditingControllers while the dialog is animating out.
    final result = await showDialog<Product>(
      context: context,
      builder: (_) => _ProductEditorDialog(existing: existing),
    );

    if (result == null || !mounted) return;

    try {
      late final Map<String, dynamic> response;

      if (existing == null) {
        // Create the product in the backend and Supabase.
        response = await ApiService.createProduct(
          name: result.name,
          price: result.price,
          stock: result.stock,
          lowStockAt: result.lowStockAt,
        );
      } else {
        // Update the existing product in the backend and Supabase.
        response = await ApiService.updateProduct(
          productId: existing.id,
          name: result.name,
          price: result.price,
          stock: result.stock,
          lowStockAt: result.lowStockAt,
        );
      }

      final savedProduct = Product.fromJson(response);

      if (!mounted) return;
      setState(() {
        final index = _products.indexWhere((p) => p.id == savedProduct.id);
        if (index >= 0) {
          _products[index] = savedProduct;
        } else {
          _products.add(savedProduct);
        }
      });

      _showMessage(
        existing == null
            ? 'Product added to your shop successfully.'
            : 'Product updated successfully.',
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        existing == null
            ? 'Could not add product to server: $e'
            : 'Could not update product on server: $e',
      );
    }
  }

  Future<void> _adjustStock(Product product) async {
    final value = await showDialog<int>(
      context: context,
      builder: (_) => _StockEditorDialog(product: product),
    );
    if (value == null || !mounted) return;

    try {
      // Send the new stock quantity to FastAPI/Supabase.
      final response = await ApiService.updateStock(
        productId: product.id,
        quantity: value,
      );
      final updatedProduct = Product.fromJson(response);

      if (!mounted) return;
      setState(() {
        final index = _products.indexWhere((p) => p.id == updatedProduct.id);
        if (index >= 0) {
          _products[index] = updatedProduct;
        }
      });
      _showMessage('Stock updated successfully on the server.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not update stock on server: $e');
    }
  }

  Future<void> _manualSale() async {
    final result = await showDialog<SaleRecord>(
      context: context,
      builder: (_) => _ManualSaleDialog(products: List<Product>.of(_products)),
    );
    if (result != null && mounted) {
      await _confirmSale(result);
    }
  }

  Future<void> _editShopName() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _ShopNameDialog(initialName: _shopName),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    setState(() => _shopName = name.trim());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_shopNameKey, name.trim());
  }

  @override
void dispose() {
    _voiceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      _buildInventory(),
      _buildReports(),
      _buildSettings(),
    ];
    return Scaffold(
      body: SafeArea(child: _loading
          ? const Center(child: CircularProgressIndicator(color: primaryGreen))
          : IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final recent = _sales.take(6).toList();
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
        Row(children: [
          Container(height: 46, width: 46, decoration: BoxDecoration(color: primaryGreen, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.storefront, color: gold, size: 27)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('KadaiKural', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryGreen)),
            Text(_shopName, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ])),
          IconButton(onPressed: _editShopName, icon: const Icon(Icons.edit_outlined)),
        ]),
        const SizedBox(height: 24),
        const Text('Vanakkam! 👋', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: primaryGreen)),
        const SizedBox(height: 5),
        const Text('Your shop, managed by your voice.', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 20),
        _buildVoiceCard(),
        const SizedBox(height: 25),
        _sectionTitle("Today's overview"),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _statCard("Today's sales", '₹${_todaySales.toStringAsFixed(0)}', Icons.currency_rupee, lightGreen, primaryGreen)),
          const SizedBox(width: 12),
          Expanded(child: _statCard('Transactions', '$_todayTransactions', Icons.receipt_long, const Color(0xFFFFF3D8), const Color(0xFF986C0A))),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _statCard('Products', '${_products.length}', Icons.inventory_2_outlined, const Color(0xFFE9E8FA), const Color(0xFF6254A3))),
          const SizedBox(width: 12),
          Expanded(child: _statCard('Low stock', '$_lowStockCount', Icons.warning_amber, const Color(0xFFFFE9E7), const Color(0xFFC34B3D))),
        ]),
        const SizedBox(height: 24),
        _sectionTitle('Quick actions'),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _actionCard(Icons.add_shopping_cart, 'Add sale', _manualSale)),
          const SizedBox(width: 10),
          Expanded(child: _actionCard(Icons.add_box_outlined, 'Add product', () => _addOrEditProduct())),
          const SizedBox(width: 10),
          Expanded(child: _actionCard(Icons.bar_chart, 'Reports', () => setState(() => _tab = 2))),
        ]),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _sectionTitle('Recent transactions'),
          TextButton(onPressed: () => setState(() => _tab = 2), child: const Text('View reports')),
        ]),
        if (recent.isEmpty)
          _emptyCard('No sales recorded today', 'Use NIRA or Add sale to record your first transaction.')
        else
          ...recent.map(_saleTile),
        const SizedBox(height: 16),
        const Center(child: Text('KadaiKural • The Voice of Every Shop ❤️', style: TextStyle(color: Colors.black45, fontSize: 12))),
      ]),
    );
  }

  Widget _buildVoiceCard() {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(color: primaryGreen, borderRadius: BorderRadius.circular(24)),
      child: Column(children: [
        const Row(children: [Icon(Icons.auto_awesome, color: gold, size: 20), SizedBox(width: 8),
          Text('YOUR VOICE ASSISTANT', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 18),
        const Text('Vanakkam! Naan NIRA.', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('உங்கள் கடைக்கு நான் எப்படி உதவலாம்?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isInitializing ? null : _toggleNiraWakeWord,
            style: FilledButton.styleFrom(
              backgroundColor: _niraEnabled ? Colors.redAccent : gold,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            icon: Icon(_niraEnabled ? Icons.stop_circle_outlined : Icons.record_voice_over),
            label: Text(_niraEnabled ? 'STOP NIRA' : 'START NIRA'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _niraEnabled ? 'NIRA is on standby. Say “Hey Nira”.' : 'Turn on NIRA to use the wake word.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 14),
        const Text('RECOGNITION LANGUAGE', style: TextStyle(color: Colors.white60, fontSize: 10, letterSpacing: 1.2)),
        DropdownButton<String>(
          value: _availableLocales.contains(_selectedLocale) ? _selectedLocale : null,
          dropdownColor: primaryGreen,
          underline: Container(height: 1, color: Colors.white30),
          iconEnabledColor: gold,
          hint: const Text('Select language', style: TextStyle(color: Colors.white)),
          style: const TextStyle(color: Colors.white),
          items: _availableLocales.map((locale) => DropdownMenuItem(
            value: locale,
            child: Text(locale.toLowerCase().startsWith('ta') ? 'தமிழ்' :
              locale.toLowerCase().startsWith('en') ? 'English' : locale),
          )).toList(),
          onChanged: (_isListening || _niraEnabled) ? null : _changeLocale,
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _niraEnabled ? null : _toggleMicrophone,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 82, width: 82,
            decoration: BoxDecoration(
              color: _isListening ? Colors.redAccent : (_niraEnabled ? Colors.white38 : gold),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: (_isListening ? Colors.red : gold).withValues(alpha: .28), blurRadius: 18, spreadRadius: 3)],
            ),
            child: Icon(_isListening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
          ),
        ),
        const SizedBox(height: 10),
        Text(_niraEnabled ? 'WAKE WORD MODE ACTIVE' : (_isListening ? 'TAP TO STOP' : 'TAP TO SPEAK'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.3)),
        const SizedBox(height: 7),
        Text(_voiceStatus, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (_recognizedText.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(width: double.infinity, padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('NIRA HEARD', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 10)),
              const SizedBox(height: 6),
              Text(_recognizedText, style: const TextStyle(color: Colors.white)),
            ])),
        ],
        const SizedBox(height: 10),
        const Text('Tamil • English • Tanglish', style: TextStyle(color: Colors.white60, fontSize: 12)),
      ]),
    );
  }

  Widget _buildInventory() {
    final sorted = [..._products]..sort((a, b) {
      final al = a.stock <= a.lowStockAt ? 0 : 1;
      final bl = b.stock <= b.lowStockAt ? 0 : 1;
      return al.compareTo(bl);
    });
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(title: const Text('Inventory'), actions: [
        IconButton(onPressed: () => _addOrEditProduct(), icon: const Icon(Icons.add_circle_outline)),
      ]),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Row(children: [
          Expanded(child: _statCard('Products', '${_products.length}', Icons.inventory_2, lightGreen, primaryGreen)),
          const SizedBox(width: 10),
          Expanded(child: _statCard('Low stock', '$_lowStockCount', Icons.warning_amber, const Color(0xFFFFE9E7), Colors.red)),
        ]),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: () => _addOrEditProduct(), icon: const Icon(Icons.add), label: const Text('Add new product')),
        const SizedBox(height: 14),
        if (sorted.isEmpty) _emptyCard('No products yet', 'Add your shop products to start tracking stock.'),
        ...sorted.map((p) => Card(
          color: Colors.white,
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            CircleAvatar(backgroundColor: p.stock <= p.lowStockAt ? const Color(0xFFFFE9E7) : lightGreen,
              child: Icon(Icons.inventory_2_outlined, color: p.stock <= p.lowStockAt ? Colors.red : primaryGreen)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
              Text('₹${p.price.toStringAsFixed(2)} each • ${p.stock} in stock',
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
              if (p.stock <= p.lowStockAt)
                const Text('LOW STOCK', style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
            ])),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') _addOrEditProduct(existing: p);
                if (v == 'stock') _adjustStock(p);
                if (v == 'delete') _deleteProduct(p);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit product')),
                PopupMenuItem(value: 'stock', child: Text('Update stock')),
                PopupMenuItem(value: 'delete', child: Text('Delete product')),
              ],
            ),
          ])),
        )),
      ]),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete product?'),
      content: Text('Remove ${product.name} from inventory? Past sales will remain.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (ok != true) return;
    setState(() => _products.removeWhere((p) => p.id == product.id));
    await _saveProducts();
  }

  Widget _buildReports() {
    final today = DateTime.now();
    final todaySales = _sales.where((s) => _sameDay(s.createdAt, today)).toList();
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weekSales = _sales.where((s) => !s.createdAt.isBefore(DateTime(weekStart.year, weekStart.month, weekStart.day))).toList();
    final productTotals = <String, double>{};
    for (final sale in todaySales) {
      productTotals[sale.product] = (productTotals[sale.product] ?? 0) + sale.amount;
    }
    final best = productTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final weekTotal = weekSales.fold<double>(0, (sum, s) => sum + s.amount);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(title: const Text('Sales reports')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Text(_dateLabel(today), style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: primaryGreen, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("TODAY'S REVENUE", style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Text('₹${_todaySales.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
            Text('$_todayTransactions transactions', style: const TextStyle(color: Colors.white70)),
          ])),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _statCard('This week', '₹${weekTotal.toStringAsFixed(0)}', Icons.calendar_view_week, lightGreen, primaryGreen)),
          const SizedBox(width: 10),
          Expanded(child: _statCard('Total sales', '${_sales.length}', Icons.receipt_long, const Color(0xFFFFF3D8), const Color(0xFF986C0A))),
        ]),
        const SizedBox(height: 22),
        _sectionTitle("Today's top products"),
        const SizedBox(height: 10),
        if (best.isEmpty) _emptyCard('No sales today', 'Your product performance will appear here after sales are recorded.')
        else ...best.map((e) => Card(color: Colors.white, child: ListTile(
          leading: const CircleAvatar(backgroundColor: lightGreen, child: Icon(Icons.trending_up, color: primaryGreen)),
          title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: Text('₹${e.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
        ))),
        const SizedBox(height: 22),
        _sectionTitle('Transaction history'),
        const SizedBox(height: 10),
        if (_sales.isEmpty) _emptyCard('No transactions yet', 'Confirmed sales will appear here.')
        else ..._sales.map(_saleTile),
        const SizedBox(height: 16),
        OutlinedButton.icon(onPressed: _exportReport, icon: const Icon(Icons.share_outlined), label: const Text('Share report summary')),
      ]),
    );
  }

  Future<void> _exportReport() async {
    final summary = '$_shopName - KadaiKural report\n'
        'Date: ${_dateLabel(DateTime.now())}\n'
        "Today's sales: ₹${_todaySales.toStringAsFixed(2)}\n"
        "Today's transactions: $_todayTransactions\n"
        'Products: ${_products.length}\n'
        'Low stock items: $_lowStockCount';
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Report summary'),
      content: SelectableText(summary),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  Widget _buildSettings() {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Card(color: Colors.white, child: ListTile(
          leading: const CircleAvatar(backgroundColor: lightGreen, child: Icon(Icons.store, color: primaryGreen)),
          title: const Text('Shop name'),
          subtitle: Text(_shopName),
          trailing: const Icon(Icons.edit_outlined),
          onTap: _editShopName,
        )),
        Card(color: Colors.white, child: ListTile(
          leading: const CircleAvatar(backgroundColor: lightGreen, child: Icon(Icons.language, color: primaryGreen)),
          title: const Text('Voice recognition language'),
          subtitle: Text(_selectedLocale.toLowerCase().startsWith('ta') ? 'தமிழ்' : 'English / $_selectedLocale'),
          trailing: DropdownButton<String>(
            value: _availableLocales.contains(_selectedLocale) ? _selectedLocale : null,
            items: _availableLocales.map((e) => DropdownMenuItem(value: e, child: Text(e.toLowerCase().startsWith('ta') ? 'தமிழ்' : e))).toList(),
            onChanged: _changeLocale,
          ),
        )),
        const SizedBox(height: 12),
        const Card(color: Colors.white, child: ListTile(
          leading: CircleAvatar(backgroundColor: lightGreen, child: Icon(Icons.smart_toy_outlined, color: primaryGreen)),
          title: Text('Voice assistant'),
          subtitle: Text('NIRA • Tamil and English voice input'),
        )),
        const Card(color: Colors.white, child: ListTile(
          leading: CircleAvatar(backgroundColor: lightGreen, child: Icon(Icons.storage_outlined, color: primaryGreen)),
          title: Text('Data storage'),
          subtitle: Text('Your products and sales are saved locally on this device.'),
        )),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _confirmClearData,
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          label: const Text('Clear all shop data', style: TextStyle(color: Colors.red)),
        ),
        const SizedBox(height: 20),
        const Center(child: Text('KadaiKural • The Voice of Every Shop', style: TextStyle(color: Colors.black45))),
      ]),
    );
  }

  Future<void> _confirmClearData() async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Clear all data?'),
      content: const Text('This permanently removes saved products and sales from this device.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear data')),
      ],
    ));
    if (ok != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_productsKey);
    await prefs.remove(_salesKey);
    if (!mounted) return;
    setState(() {
      _products.clear();
      _sales.clear();
    });
    _showMessage('Shop data cleared. Restart the app to load the starter product list.');
  }

  Widget _saleTile(SaleRecord sale) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: lightGreen, child: Icon(Icons.shopping_bag_outlined, color: primaryGreen)),
        title: Text(sale.product, style: const TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
        subtitle: Text('${sale.quantity} units • ${_timeLabel(sale.createdAt)}'),
        trailing: Text('+ ₹${sale.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
      ),
    );
  }

  String _dateLabel(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  String _timeLabel(DateTime date) {
    final h = date.hour % 12 == 0 ? 12 : date.hour % 12;
    return '$h:${date.minute.toString().padLeft(2, '0')} ${date.hour >= 12 ? 'PM' : 'AM'}';
  }

  Widget _sectionTitle(String title) => Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: primaryGreen));

  Widget _statCard(String title, String value, IconData icon, Color color, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, color: iconColor, size: 21)),
        const SizedBox(height: 12),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryGreen)),
        const SizedBox(height: 4),
        Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
      ]),
    );
  }

  Widget _actionCard(IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
        child: Column(children: [
          Icon(icon, color: primaryGreen, size: 25),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: primaryGreen)),
        ]),
      ),
    );
  }

  Widget _emptyCard(String title, String subtitle) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      const Icon(Icons.inbox_outlined, color: Colors.black38, size: 30),
      const SizedBox(height: 8),
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
      const SizedBox(height: 4),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 12)),
    ]),
  );
}
