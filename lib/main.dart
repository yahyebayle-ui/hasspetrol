import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

const _green = Color(0xFF167D57);
const _deepGreen = Color(0xFF104B39);
const _paper = Color(0xFFF4F7F5);
const _fuelNames = ['Batrool', 'Naafto', 'Kerosene'];
const _litreOptions = [1, 5, 10, 20, 50, 100, 500, 1000];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const HassPetrolApp());
}

class HassPetrolApp extends StatelessWidget {
  const HassPetrolApp({
    super.key,
    this.auth,
    this.firestore,
    this.preferences,
  });

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;
  final SharedPreferences? preferences;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HASS Petrol',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _green,
          primary: _green,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF7F9F8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE7ECE9)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _green, width: 1.5),
          ),
        ),
      ),
      home: FirebaseAuthGate(
        auth: auth ?? FirebaseAuth.instance,
        firestore: firestore ?? FirebaseFirestore.instance,
        preferences: preferences,
      ),
    );
  }
}

class FirebaseAuthGate extends StatelessWidget {
  const FirebaseAuthGate({
    required this.auth,
    required this.firestore,
    this.preferences,
    super.key,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final SharedPreferences? preferences;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _FirebaseUnavailablePage();
        }
        final user = snapshot.data ?? auth.currentUser;
        if (user == null) {
          return SignInPage(auth: auth);
        }
        return HassHomePage(
          key: ValueKey(user.uid),
          auth: auth,
          firestore: firestore,
          preferences: preferences,
          user: user,
        );
      },
    );
  }
}

class SignInPage extends StatefulWidget {
  const SignInPage({required this.auth, super.key});

  final FirebaseAuth auth;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_creatingAccount) {
        await widget.auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        await widget.auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _authErrorText(error.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Marka hore geli iimaylkaaga saxda ah.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Xiriirka beddelka furaha sirta ah waa la diray.'),
          ),
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _authErrorText(error.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCreate = _creatingAccount;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: Color(0xFFE9EEEB)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: _green,
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Icon(
                            Icons.local_gas_station_rounded,
                            color: Colors.white,
                            size: 31,
                          ),
                        ),
                      ),
                      const SizedBox(height: 17),
                      const Text(
                        'HASS PETROL',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _deepGreen,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isCreate
                            ? 'Sameyso akoon si aad xogta ganacsiga u kaydsato.'
                            : 'Gal akoonkaaga si aad u maamusho xarunta.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Iimaylka',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (!email.contains('@') || email.startsWith('@')) {
                            return 'Fadlan geli iimayl sax ah.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscurePassword,
                        autofillHints: isCreate
                            ? const [AutofillHints.newPassword]
                            : const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Furaha sirta ah',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if ((value ?? '').length < 6) {
                            return 'Furaha sirta ahi ha ka koobnaado ugu yaraan 6 xaraf.';
                          }
                          return null;
                        },
                      ),
                      if (isCreate) ...[
                        const SizedBox(height: 13),
                        TextFormField(
                          controller: _confirmation,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Ku celi furaha sirta ah',
                            prefixIcon: Icon(Icons.lock_reset_outlined),
                          ),
                          validator: (value) => value != _password.text
                              ? 'Labada furaha sirta ahi isma waafaqaan.'
                              : null,
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Color(0xFFB63B3B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(isCreate ? 'Samee akoon' : 'Gal'),
                      ),
                      if (!isCreate)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _busy ? null : _resetPassword,
                            child: const Text('Furaha sirta ah ma illowday?'),
                          ),
                        ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _creatingAccount = !_creatingAccount;
                                _error = null;
                              }),
                        child: Text(
                          isCreate
                              ? 'Akoon ma leedahay? Gal'
                              : 'Akoon ma lihid? Samee mid cusub',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FirebaseUnavailablePage extends StatelessWidget {
  const _FirebaseUnavailablePage();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Firebase hadda lama heli karo. Fadlan mar kale isku day.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}

String _authErrorText(String code) => switch (code) {
  'invalid-email' => 'Iimaylka aad gelisay sax ma aha.',
  'user-not-found' || 'wrong-password' || 'invalid-credential' =>
    'Iimaylka ama furaha sirta ah waa khalad.',
  'email-already-in-use' => 'Iimaylkan akoon ayaa hore loogu sameeyay.',
  'weak-password' => 'Furaha sirta ahi waa daciif; isticmaal ugu yaraan 6 xaraf.',
  'too-many-requests' => 'Isku-dayo badan ayaa dhacay; wax yar sug.',
  'network-request-failed' =>
    'Shabakadda lama heli karo; hubi internet-kaaga.',
  'operation-not-allowed' =>
    'Gelitaanka iimaylka weli Firebase lagama hawlgelin.',
  _ => 'Gelitaanku wuu fashilmay. Fadlan mar kale isku day.',
};

String _firestoreErrorText(FirebaseException error) => switch (error.code) {
  'permission-denied' =>
    'Hubi in xeerarka Firestore ay u oggol yihiin akoonkan.',
  'unavailable' || 'deadline-exceeded' =>
    'Hubi internet-kaaga oo isku day mar kale.',
  'resource-exhausted' =>
    'Xadka adeegga Firebase ayaa la gaaray; isku day mar dambe.',
  _ => 'Fadlan hubi habaynta Firebase (${error.code}).',
};

class FuelStock {
  FuelStock({this.litres = 0, this.price = 0, this.averageCost = 0});

  double litres;
  double price;
  double averageCost;

  Map<String, Object> toJson() => {
    'litres': litres,
    'price': price,
    'averageCost': averageCost,
  };

  factory FuelStock.fromJson(Map<String, dynamic> json) => FuelStock(
    litres: (json['litres'] as num?)?.toDouble() ?? 0,
    price: (json['price'] as num?)?.toDouble() ?? 0,
    averageCost: (json['averageCost'] as num?)?.toDouble() ?? 0,
  );
}

class Activity {
  Activity({
    required this.kind,
    required this.title,
    required this.fuel,
    required this.quantity,
    required this.amount,
    required this.date,
    this.cost = 0,
    this.payment = 'Caddaan',
    this.category = '',
  });

  String kind;
  String title;
  String fuel;
  double quantity;
  double amount;
  DateTime date;
  double cost;
  String payment;
  String category;

  Map<String, Object> toJson() => {
    'kind': kind,
    'title': title,
    'fuel': fuel,
    'quantity': quantity,
    'amount': amount,
    'date': date.toIso8601String(),
    'cost': cost,
    'payment': payment,
    'category': category,
  };

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
    kind: json['kind'] as String? ?? '',
    title: json['title'] as String? ?? '',
    fuel: json['fuel'] as String? ?? '',
    quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
    cost: (json['cost'] as num?)?.toDouble() ?? 0,
    payment: json['payment'] as String? ?? 'Caddaan',
    category: json['category'] as String? ?? '',
  );
}

class StaffMember {
  StaffMember({required this.name, required this.role, this.phone = ''});

  String name;
  String role;
  String phone;

  Map<String, String> toJson() => {'name': name, 'role': role, 'phone': phone};

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
    name: json['name'] as String? ?? '',
    role: json['role'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
  );
}

class BusinessData {
  BusinessData() : stocks = {for (final name in _fuelNames) name: FuelStock()};

  Map<String, FuelStock> stocks;
  List<Activity> activities = [];
  List<StaffMember> staff = [];

  Map<String, Object> toJson() => {
    'stocks': {
      for (final entry in stocks.entries) entry.key: entry.value.toJson(),
    },
    'activities': activities.map((item) => item.toJson()).toList(),
    'staff': staff.map((item) => item.toJson()).toList(),
  };

  factory BusinessData.fromJson(Map<String, dynamic> json) {
    final data = BusinessData();
    final savedStocks = json['stocks'];
    if (savedStocks is Map) {
      for (final name in _fuelNames) {
        final stock = savedStocks[name];
        if (stock is Map) {
          data.stocks[name] = FuelStock.fromJson(
            Map<String, dynamic>.from(stock),
          );
        }
      }
    }
    final savedActivities = json['activities'];
    if (savedActivities is List) {
      data.activities = savedActivities
          .whereType<Map>()
          .map((item) => Activity.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
    final savedStaff = json['staff'];
    if (savedStaff is List) {
      data.staff = savedStaff
          .whereType<Map>()
          .map((item) => StaffMember.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
    return data;
  }
}

class HassHomePage extends StatefulWidget {
  const HassHomePage({
    required this.auth,
    required this.firestore,
    required this.user,
    this.preferences,
    super.key,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final User user;
  final SharedPreferences? preferences;

  @override
  State<HassHomePage> createState() => _HassHomePageState();
}

class _HassHomePageState extends State<HassHomePage> {
  static const _sections = [
    'Bogga Hore',
    'Maamulka Shidaalka',
    'Iibka',
    'Lacagaha',
    'Kharashaadka',
    'Faa’iidada',
    'Warbixinnada',
    'Shaqaalaha',
  ];
  static const _icons = [
    Icons.grid_view_rounded,
    Icons.local_gas_station_rounded,
    Icons.point_of_sale_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.receipt_long_rounded,
    Icons.trending_up_rounded,
    Icons.bar_chart_rounded,
    Icons.groups_rounded,
  ];

  BusinessData _data = BusinessData();
  int _selected = 0;
  bool _loading = true;
  String _reportRange = 'Maalinle';
  late SharedPreferences _preferences;
  String get _localKey => 'hass_petrol_business_data_${widget.user.uid}';
  DocumentReference<Map<String, dynamic>> get _businessDocument =>
      widget.firestore.collection('businesses').doc(widget.user.uid);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _preferences = widget.preferences ?? await SharedPreferences.getInstance();
    try {
      final snapshot = await _businessDocument.get();
      if (snapshot.exists) {
        final payload = snapshot.data()?['payload'];
        if (payload is! Map) {
          throw const FormatException('Xogta Firebase qaab khaldan ayay leedahay.');
        }
        _data = BusinessData.fromJson(Map<String, dynamic>.from(payload));
      } else {
        await _loadLocalData(migrateLegacyData: true);
        await _businessDocument.set({
          'payload': _data.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      final cached = await _preferences.setString(
        _localKey,
        jsonEncode(_data.toJson()),
      );
      if (!cached) _notify('Xogta qalabka laguma kaydin karin.', error: true);
    } on FirebaseException catch (error) {
      await _loadLocalData(migrateLegacyData: true);
      _notify(
        'Xogta Firebase lama heli karin; xogta qalabka ayaa la adeegsanayaa. ${_firestoreErrorText(error)}',
        error: true,
      );
    } on FormatException {
      await _loadLocalData(migrateLegacyData: true);
      _notify(
        'Xogta Firebase qaab sax ah ma lahayn; xogta qalabka ayaa la adeegsanayaa.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadLocalData({bool migrateLegacyData = false}) async {
    var saved = _preferences.getString(_localKey);
    if (saved == null && migrateLegacyData) {
      saved = _preferences.getString('hass_petrol_business_data');
      if (saved != null) {
        await _preferences.setString(_localKey, saved);
        await _preferences.remove('hass_petrol_business_data');
      }
    }
    if (saved == null) return;
    try {
      final decoded = jsonDecode(saved);
      if (decoded is Map<String, dynamic>) {
        _data = BusinessData.fromJson(decoded);
      }
    } on FormatException {
      _notify('Xogtii qalabka lama akhrin karin; xog cusub ayaa la bilaabay.');
    }
  }

  Future<bool> _saveData() async {
    final payload = _data.toJson();
    final saved = await _preferences.setString(_localKey, jsonEncode(payload));
    if (!saved) {
      _notify('Xogta qalabka laguma kaydin karin.', error: true);
    }
    try {
      await _businessDocument.set({
        'payload': payload,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      _notify(
        'Xogta qalabka waa la kaydiyay, balse Firebase lama waafajin. ${_firestoreErrorText(error)}',
        error: true,
      );
      return false;
    }
    return saved;
  }

  Future<void> _signOut() async {
    try {
      await widget.auth.signOut();
    } on FirebaseAuthException catch (error) {
      _notify(_authErrorText(error.code), error: true);
    }
  }

  void _notify(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? const Color(0xFFB63B3B) : _deepGreen,
        ),
      );
  }

  double get _cashBalance {
    var balance = 0.0;
    for (final item in _data.activities) {
      if (item.kind == 'iib' && item.payment == 'Caddaan') {
        balance += item.amount;
      } else if (item.kind == 'kayd' || item.kind == 'kharash') {
        balance -= item.amount;
      }
    }
    return balance;
  }

  double get _totalProfit => _data.activities.fold<double>(
    0,
    (total, item) => total + _profitFor(item),
  );

  double _profitFor(Activity item) {
    if (item.kind == 'iib') return item.amount - item.cost;
    if (item.kind == 'kharash') return -item.amount;
    return 0;
  }

  double _salesFor(Iterable<Activity> activities) => activities
      .where((item) => item.kind == 'iib')
      .fold(0, (total, item) => total + item.amount);

  double _profitForActivities(Iterable<Activity> activities) =>
      activities.fold(0, (total, item) => total + _profitFor(item));

  List<Activity> get _latestActivities {
    final list = [..._data.activities]
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  void _changeSection(int index) {
    setState(() => _selected = index);
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Scaffold(
          appBar: AppBar(
            titleSpacing: wide ? 28 : 0,
            title: Row(
              children: [
                if (!wide) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _green,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.local_gas_station_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wide ? _sections[_selected] : 'HASS PETROL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!wide)
                        const Text(
                          'Nidaamka maamulka xarunta',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (wide && widget.user.email != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        widget.user.email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(right: wide ? 20 : 6),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 15),
                    const SizedBox(width: 7),
                    Text(_dateLabel(DateTime.now())),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ka bax akoonka',
                onPressed: _signOut,
                visualDensity: wide ? null : VisualDensity.compact,
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          drawer: wide
              ? null
              : Drawer(child: SafeArea(child: _navigationPanel(drawer: true))),
          body: wide
              ? Row(
                  children: [
                    SizedBox(width: 260, child: _navigationPanel()),
                    Expanded(child: _pageBody()),
                  ],
                )
              : _pageBody(),
        );
      },
    );
  }

  Widget _navigationPanel({bool drawer = false}) {
    return Container(
      color: _deepGreen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!drawer)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 23, 16, 25),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.local_gas_station_rounded,
                      color: _green,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HASS PETROL',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .5,
                          ),
                        ),
                        Text(
                          'Maamulka xarunta',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 12, 14),
              child: Text(
                'QAYBAHA NIDAAMKA',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ),
          for (var index = 0; index < _sections.length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Material(
                color: _selected == index
                    ? Colors.white.withValues(alpha: .14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _changeSection(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _icons[index],
                          color: _selected == index
                              ? Colors.white
                              : Colors.white70,
                          size: 19,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _sections[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _selected == index
                                  ? Colors.white
                                  : Colors.white70,
                              fontSize: 13,
                              fontWeight: _selected == index
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.cloud_done_outlined,
                    color: Colors.white,
                    size: 19,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Xogta si toos ah ayaa loo kaydiyaa',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: _buildSection(),
        ),
      ),
    );
  }

  Widget _buildSection() {
    switch (_selected) {
      case 0:
        return _dashboard();
      case 1:
        return _fuelManagement();
      case 2:
        return _salesPage();
      case 3:
        return _paymentsPage();
      case 4:
        return _expensesPage();
      case 5:
        return _profitPage();
      case 6:
        return _reportsPage();
      case 7:
        return _staffPage();
      default:
        return _dashboard();
    }
  }

  Widget _intro(String title, String subtitle, {Widget? action}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF202A25),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    );
  }

  Widget _dashboard() {
    final today = DateTime.now();
    final todays = _data.activities.where((item) => _sameDay(item.date, today));
    final todaySales = _salesFor(todays);
    final todayProfit = _profitForActivities(todays);
    final totalLitres = _data.stocks.values.fold<double>(
      0,
      (total, stock) => total + stock.litres,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _intro(
          'Soo dhawoow, HASS Petrol',
          'Halkan ka eeg xaaladda guud ee xaruntaada.',
          action: _primaryButton(
            label: 'Diiwaangeli iib',
            icon: Icons.add_shopping_cart_rounded,
            onPressed: _showSaleForm,
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth >= 1100
                ? 4
                : constraints.maxWidth >= 650
                ? 2
                : 1;
            final width = (constraints.maxWidth - (count - 1) * 14) / count;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                SizedBox(
                  width: width,
                  child: _metricCard(
                    'Iibka maanta',
                    _money(todaySales),
                    Icons.point_of_sale_rounded,
                    const Color(0xFFE7F3ED),
                    _green,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _metricCard(
                    'Faa’iidada maanta',
                    _money(todayProfit),
                    Icons.trending_up_rounded,
                    const Color(0xFFEAF1FF),
                    const Color(0xFF4169BB),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _metricCard(
                    'Kaydka shidaalka',
                    '${_number(totalLitres)} L',
                    Icons.local_gas_station_rounded,
                    const Color(0xFFFFF3DF),
                    const Color(0xFFC17A14),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _metricCard(
                    'Lacagta caddaanka',
                    _money(_cashBalance),
                    Icons.account_balance_wallet_rounded,
                    const Color(0xFFF2EAFE),
                    const Color(0xFF8055AA),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final stock = _stockOverview();
            final recent = _recentCard();
            if (constraints.maxWidth < 850) {
              return Column(
                children: [stock, const SizedBox(height: 18), recent],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: stock),
                const SizedBox(width: 18),
                Expanded(flex: 4, child: recent),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        _quickActions(),
      ],
    );
  }

  Widget _metricCard(
    String title,
    String value,
    IconData icon,
    Color background,
    Color foreground,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EEEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: foreground, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Color(0xFF202A25),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stockOverview() {
    return _panel(
      title: 'Xaaladda kaydka',
      subtitle: 'Kaydka hadda yaalla nooc kasta',
      trailing: TextButton(
        onPressed: () => _changeSection(1),
        child: const Text('Maamul kaydka'),
      ),
      child: Column(
        children: [
          for (final name in _fuelNames)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _stockRow(name, compact: true),
            ),
        ],
      ),
    );
  }

  Widget _recentCard() {
    final recent = _latestActivities.take(5).toList();
    return _panel(
      title: 'Dhaqdhaqaaqyadii u dambeeyay',
      subtitle: 'Diiwaannadii ugu dambeeyay ee xarunta',
      trailing: TextButton(
        onPressed: () => _changeSection(3),
        child: const Text('Dhammaan'),
      ),
      child: recent.isEmpty
          ? _emptyMessage('Weli wax dhaqdhaqaaq ah lama diiwaangelin.')
          : Column(children: [for (final item in recent) _activityRow(item)]),
    );
  }

  Widget _quickActions() => _panel(
    title: 'Hawlo degdeg ah',
    subtitle: 'Diiwaangeli hawlaha maalinlaha ah',
    child: Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: _showStockForm,
          icon: const Icon(Icons.local_gas_station_outlined),
          label: const Text('Shidaal soo geli'),
        ),
        OutlinedButton.icon(
          onPressed: _showSaleForm,
          icon: const Icon(Icons.add_shopping_cart_outlined),
          label: const Text('Diiwaangeli iib'),
        ),
        OutlinedButton.icon(
          onPressed: _showExpenseForm,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Diiwaangeli kharash'),
        ),
        OutlinedButton.icon(
          onPressed: _showStaffForm,
          icon: const Icon(Icons.person_add_alt_1_outlined),
          label: const Text('Shaqaale ku dar'),
        ),
      ],
    ),
  );

  Widget _fuelManagement() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _intro(
        'Maamulka shidaalka',
        'La soco shidaalka soo galay, iibka baxay, kaydka iyo qiimaha litirkiiba.',
        action: _primaryButton(
          label: 'Shidaal soo geli',
          icon: Icons.add_rounded,
          onPressed: _showStockForm,
        ),
      ),
      LayoutBuilder(
        builder: (context, constraints) {
          final count = constraints.maxWidth > 900 ? 3 : 1;
          final width = (constraints.maxWidth - (count - 1) * 14) / count;
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final name in _fuelNames)
                SizedBox(width: width, child: _fuelCard(name)),
            ],
          );
        },
      ),
      const SizedBox(height: 20),
      _panel(
        title: 'Dhaqdhaqaaqa shidaalka',
        subtitle: 'Gelinta kaydka iyo iibka shidaalka',
        child: _activityTable(
          _latestActivities.where(
            (item) => item.kind == 'kayd' || item.kind == 'iib',
          ),
        ),
      ),
    ],
  );

  Widget _fuelCard(String name) {
    final stock = _data.stocks[name]!;
    final ratio = stock.litres <= 0
        ? 0.0
        : (stock.litres / 1000).clamp(0.0, 1.0);
    return _panel(
      title: name,
      subtitle: 'Kaydka iyo qiimaha hadda',
      trailing: IconButton(
        tooltip: 'Beddel qiimaha',
        onPressed: () => _showPriceForm(name),
        icon: const Icon(Icons.edit_outlined, size: 19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_number(stock.litres)} L',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            'Qiimaha iibka: ${_money(stock.price)} / L',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0xFFE8EEEA),
              color: _green,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Celcelis kharash: ${_money(stock.averageCost)} / L',
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ),
              TextButton(
                onPressed: () => _showPriceForm(name),
                child: const Text('Qiime deji'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stockRow(String name, {bool compact = false}) {
    final stock = _data.stocks[name]!;
    final total = _data.stocks.values.fold<double>(
      0,
      (total, item) => total + item.litres,
    );
    final ratio = total <= 0 ? 0.0 : (stock.litres / total).clamp(0.0, 1.0);
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFE7F3ED),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.local_gas_station_outlined,
            color: _green,
            size: 19,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${_number(stock.litres)} L',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: compact ? ratio : 0,
                  minHeight: 5,
                  backgroundColor: const Color(0xFFE8EEEA),
                  color: _green,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _salesPage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _intro(
        'Iibka shidaalka',
        'Diiwaangeli iib cusub, hubi lacag-bixinta iyo taariikhda iibka.',
        action: _primaryButton(
          label: 'Iib cusub',
          icon: Icons.add_shopping_cart_rounded,
          onPressed: _showSaleForm,
        ),
      ),
      _summaryStrip([
        _summaryItem(
          'Iibka guud',
          _money(_salesFor(_data.activities)),
          Icons.payments_outlined,
        ),
        _summaryItem(
          'Iibka maanta',
          _money(
            _salesFor(
              _data.activities.where(
                (item) =>
                    item.kind == 'iib' && _sameDay(item.date, DateTime.now()),
              ),
            ),
          ),
          Icons.today_outlined,
        ),
        _summaryItem(
          'Iibka amaahda',
          _money(
            _data.activities
                .where((item) => item.kind == 'iib' && item.payment == 'Amaah')
                .fold(0.0, (total, item) => total + item.amount),
          ),
          Icons.pending_actions_outlined,
        ),
      ]),
      const SizedBox(height: 20),
      _panel(
        title: 'Diiwaanka iibka',
        subtitle: 'Iib kasta waxaa si toos ah looga jaraa kaydka',
        child: _activityTable(
          _latestActivities.where((item) => item.kind == 'iib'),
        ),
      ),
    ],
  );

  Widget _paymentsPage() {
    final entries = _latestActivities.where(
      (item) =>
          item.kind == 'iib' || item.kind == 'kayd' || item.kind == 'kharash',
    );
    final incoming = _data.activities
        .where((item) => item.kind == 'iib' && item.payment == 'Caddaan')
        .fold(0.0, (total, item) => total + item.amount);
    final outgoing = _data.activities
        .where((item) => item.kind == 'kayd' || item.kind == 'kharash')
        .fold(0.0, (total, item) => total + item.amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _intro(
          'Lacagaha soo gala iyo kuwa baxa',
          'Xisaabtu waxay ka dhalataa iibka caddaanka ah, shidaal-iibsiga iyo kharashaadka.',
        ),
        _summaryStrip([
          _summaryItem('Lacag soo gashay', _money(incoming), Icons.south_west),
          _summaryItem('Lacag baxday', _money(outgoing), Icons.north_east),
          _summaryItem(
            'Hadhaaga lacagta',
            _money(_cashBalance),
            Icons.account_balance_wallet_outlined,
          ),
        ]),
        const SizedBox(height: 20),
        _panel(
          title: 'Diiwaanka lacagaha',
          subtitle: 'Dhammaan lacagaha ganacsiga soo galay iyo kuwa baxay',
          child: _activityTable(entries, showCashDirection: true),
        ),
      ],
    );
  }

  Widget _expensesPage() {
    final expenses = _latestActivities.where((item) => item.kind == 'kharash');
    final total = _data.activities
        .where((item) => item.kind == 'kharash')
        .fold(0.0, (total, item) => total + item.amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _intro(
          'Kharashaadka',
          'Diiwaangeli kharashaadka kale ee hawlgalka xarunta.',
          action: _primaryButton(
            label: 'Kharash cusub',
            icon: Icons.add_rounded,
            onPressed: _showExpenseForm,
          ),
        ),
        _summaryStrip([
          _summaryItem('Kharashka guud', _money(total), Icons.receipt_long),
          _summaryItem(
            'Kharashka maanta',
            _money(
              _data.activities
                  .where(
                    (item) =>
                        item.kind == 'kharash' &&
                        _sameDay(item.date, DateTime.now()),
                  )
                  .fold(0.0, (total, item) => total + item.amount),
            ),
            Icons.today_outlined,
          ),
        ]),
        const SizedBox(height: 20),
        _panel(
          title: 'Diiwaanka kharashaadka',
          subtitle:
              'Kharashaadka waxaa laga jaraa lacagta caddaanka iyo faa’iidada',
          child: _activityTable(expenses),
        ),
      ],
    );
  }

  Widget _profitPage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _intro(
        'Faa’iidada iyo khasaaraha',
        'Faa’iido = iibka − qiimaha shidaalka la iibiyay − kharashaadka kale.',
      ),
      _summaryStrip([
        _summaryItem(
          'Faa’iidada guud',
          _money(_totalProfit),
          Icons.trending_up_rounded,
        ),
        _summaryItem(
          'Iibka guud',
          _money(_salesFor(_data.activities)),
          Icons.point_of_sale_outlined,
        ),
        _summaryItem(
          'Kharashaadka kale',
          _money(
            _data.activities
                .where((item) => item.kind == 'kharash')
                .fold(0.0, (total, item) => total + item.amount),
          ),
          Icons.money_off_csred_outlined,
        ),
      ]),
      const SizedBox(height: 20),
      _panel(
        title: 'Xisaabta faa’iidada',
        subtitle: 'Shidaalka kaydka loo soo iibiyay waxaa laga saaraa faa’iidada marka la iibiyo.',
        child: Column(
          children: [
            _calculationRow(
              'Iibka shidaalka',
              _money(_salesFor(_data.activities)),
            ),
            _calculationRow(
              'Qiimaha shidaalka la iibiyay',
              _money(
                _data.activities
                    .where((item) => item.kind == 'iib')
                    .fold(0.0, (total, item) => total + item.cost),
              ),
              negative: true,
            ),
            _calculationRow(
              'Kharashaadka hawlgalka',
              _money(
                _data.activities
                    .where((item) => item.kind == 'kharash')
                    .fold(0.0, (total, item) => total + item.amount),
              ),
              negative: true,
            ),
            const Divider(height: 24),
            _calculationRow(
              'Faa’iidada saafiga ah',
              _money(_totalProfit),
              bold: true,
            ),
          ],
        ),
      ),
    ],
  );

  Widget _reportsPage() {
    final selected = _data.activities.where((item) {
      final now = DateTime.now();
      if (_reportRange == 'Maalinle') return _sameDay(item.date, now);
      if (_reportRange == 'Toddobaadle') {
        final start = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: now.weekday - 1));
        return !item.date.isBefore(start);
      }
      return item.date.year == now.year && item.date.month == now.month;
    }).toList();
    final sales = _salesFor(selected);
    final cashIn = selected
        .where((item) => item.kind == 'iib' && item.payment == 'Caddaan')
        .fold(0.0, (total, item) => total + item.amount);
    final cashOut = selected
        .where((item) => item.kind == 'kayd' || item.kind == 'kharash')
        .fold(0.0, (total, item) => total + item.amount);
    final litresSold = selected
        .where((item) => item.kind == 'iib')
        .fold(0.0, (total, item) => total + item.quantity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _intro(
          'Warbixinnada',
          'Soo koobid iibka, lacagaha, shidaalka iyo faa’iidada muddada la doortay.',
          action: DropdownButton<String>(
            value: _reportRange,
            borderRadius: BorderRadius.circular(12),
            items: const [
              DropdownMenuItem(value: 'Maalinle', child: Text('Maalinle')),
              DropdownMenuItem(
                value: 'Toddobaadle',
                child: Text('Toddobaadle'),
              ),
              DropdownMenuItem(value: 'Bille', child: Text('Bille')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _reportRange = value);
            },
          ),
        ),
        _summaryStrip([
          _summaryItem('Iibka muddada', _money(sales), Icons.point_of_sale),
          _summaryItem(
            'Faa’iidada muddada',
            _money(_profitForActivities(selected)),
            Icons.trending_up,
          ),
          _summaryItem(
            'Litir la iibiyay',
            '${_number(litresSold)} L',
            Icons.local_gas_station,
          ),
          _summaryItem(
            'Lacagta caddaanka',
            _money(cashIn - cashOut),
            Icons.account_balance_wallet_outlined,
          ),
        ]),
        const SizedBox(height: 20),
        _panel(
          title: 'Faahfaahinta warbixinta $_reportRange',
          subtitle: 'Dhaqdhaqaaqyada muddada la doortay',
          child: _activityTable(
            selected..sort((a, b) => b.date.compareTo(a.date)),
          ),
        ),
      ],
    );
  }

  Widget _staffPage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _intro(
        'Maamulka shaqaalaha',
        'Diiwaangeli shaqaalaha iyo xogtooda xiriirka.',
        action: _primaryButton(
          label: 'Shaqaale ku dar',
          icon: Icons.person_add_alt_1_rounded,
          onPressed: _showStaffForm,
        ),
      ),
      _summaryStrip([
        _summaryItem(
          'Shaqaalaha diiwaangashan',
          '${_data.staff.length}',
          Icons.groups_outlined,
        ),
      ]),
      const SizedBox(height: 20),
      _panel(
        title: 'Liiska shaqaalaha',
        subtitle: 'Xogta shaqaalaha xarunta',
        child: _data.staff.isEmpty
            ? _emptyMessage('Weli shaqaale lama diiwaangelin.')
            : Column(
                children: [
                  for (var index = 0; index < _data.staff.length; index++)
                    _staffRow(_data.staff[index], index),
                ],
              ),
      ),
    ],
  );

  Widget _summaryStrip(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth > 900
            ? children.length.clamp(1, 4)
            : constraints.maxWidth > 570
            ? 2
            : 1;
        final width = (constraints.maxWidth - (count - 1) * 12) / count;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: children
              .map((child) => SizedBox(width: width, child: child))
              .toList(),
        );
      },
    );
  }

  Widget _summaryItem(String title, String value, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE9EEEB)),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0xFFE7F3ED),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _green, size: 19),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _panel({
    required String title,
    required String subtitle,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EEEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _activityTable(
    Iterable<Activity> source, {
    bool showCashDirection = false,
  }) {
    final items = source.toList();
    if (items.isEmpty) return _emptyMessage('Diiwaan lama helin.');
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 700),
        child: DataTable(
          headingRowHeight: 42,
          dataRowMinHeight: 52,
          dataRowMaxHeight: 60,
          horizontalMargin: 8,
          columnSpacing: 26,
          columns: [
            const DataColumn(label: Text('Hawlgal')),
            const DataColumn(label: Text('Nooca shidaalka')),
            const DataColumn(label: Text('Tirada')),
            const DataColumn(label: Text('Taariikhda')),
            if (showCashDirection) const DataColumn(label: Text('Socodka')),
            const DataColumn(label: Text('Lacagta')),
          ],
          rows: items.map((item) {
            final isIncome = item.kind == 'iib' && item.payment == 'Caddaan';
            return DataRow(
              cells: [
                DataCell(_kindBadge(item)),
                DataCell(Text(item.fuel.isEmpty ? item.category : item.fuel)),
                DataCell(
                  Text(
                    item.quantity == 0 ? '—' : '${_number(item.quantity)} L',
                  ),
                ),
                DataCell(Text(_dateLabel(item.date))),
                if (showCashDirection)
                  DataCell(
                    Text(
                      isIncome ? 'Soo galay' : 'Baxay',
                      style: TextStyle(
                        color: isIncome ? _green : const Color(0xFFB95543),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                DataCell(Text(_money(item.amount))),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _kindBadge(Activity item) {
    final (label, color, background) = switch (item.kind) {
      'iib' => ('Iib', _green, const Color(0xFFE7F3ED)),
      'kayd' => (
        'Shidaal soo galay',
        const Color(0xFF4169BB),
        const Color(0xFFEAF1FF),
      ),
      _ => ('Kharash', const Color(0xFFB95543), const Color(0xFFFFECE8)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _activityRow(Activity item) {
    final isSale = item.kind == 'iib';
    final color = isSale ? _green : const Color(0xFF4169BB);
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: isSale ? const Color(0xFFE7F3ED) : const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isSale ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: color,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${_dateLabel(item.date)}${item.fuel.isEmpty ? '' : ' · ${item.fuel}'}',
                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                ),
              ],
            ),
          ),
          Text(
            '${isSale ? '+' : '-'}${_money(item.amount)}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _calculationRow(
    String label,
    String amount, {
    bool negative = false,
    bool bold = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          '${negative ? '− ' : ''}$amount',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: negative ? const Color(0xFFB95543) : _deepGreen,
          ),
        ),
      ],
    ),
  );

  Widget _staffRow(StaffMember member, int index) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFE7F3ED),
        foregroundColor: _green,
        child: Text(member.name.isEmpty ? '?' : member.name[0].toUpperCase()),
      ),
      title: Text(
        member.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        member.phone.isEmpty ? member.role : '${member.role} · ${member.phone}',
      ),
      trailing: IconButton(
        tooltip: 'Ka saar shaqaalaha',
        icon: const Icon(Icons.delete_outline, color: Color(0xFFB95543)),
        onPressed: () => _confirmDeleteStaff(index),
      ),
    ),
  );

  Widget _emptyMessage(String message) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Center(
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 31, color: Colors.black38),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    ),
  );

  Future<void> _showStockForm() async {
    String fuel = _fuelNames.first;
    int litres = 50;
    final cost = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Shidaal kaydka ku dar'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: fuel,
                    decoration: const InputDecoration(
                      labelText: 'Nooca shidaalka',
                    ),
                    items: _fuelNames
                        .map(
                          (name) =>
                              DropdownMenuItem(value: name, child: Text(name)),
                        )
                        .toList(),
                    onChanged: (value) => refresh(() => fuel = value!),
                  ),
                  const SizedBox(height: 13),
                  DropdownButtonFormField<int>(
                    initialValue: litres,
                    decoration: const InputDecoration(
                      labelText: 'Tirada litirrada',
                    ),
                    items: _litreOptions
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text('$value L'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => refresh(() => litres = value!),
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: cost,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Qiimaha lagu soo iibiyay litirkiiba',
                      prefixText: 'USD ',
                    ),
                    validator: _validateAmount,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Ka noqo'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Kaydi shidaalka'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) {
      await _disposeAfterDialog([cost]);
      return;
    }
    final unitCost = double.parse(cost.text.trim());
    await _disposeAfterDialog([cost]);
    final stock = _data.stocks[fuel]!;
    final oldValue = stock.litres * stock.averageCost;
    final newLitres = stock.litres + litres;
    stock.averageCost = (oldValue + litres * unitCost) / newLitres;
    stock.litres = newLitres;
    _data.activities.insert(
      0,
      Activity(
        kind: 'kayd',
        title: '$fuel kaydka lagu daray',
        fuel: fuel,
        quantity: litres.toDouble(),
        amount: litres * unitCost,
        cost: unitCost,
        date: DateTime.now(),
      ),
    );
    setState(() {});
    if (await _saveData()) {
      _notify('$litres L oo $fuel ah ayaa kaydka lagu daray.');
    }
  }

  Future<void> _showSaleForm() async {
    String fuel = _fuelNames.first;
    int litres = 1;
    String payment = 'Caddaan';
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) {
          final stock = _data.stocks[fuel]!;
          return AlertDialog(
            title: const Text('Diiwaangeli iib cusub'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: fuel,
                      decoration: const InputDecoration(
                        labelText: 'Nooca shidaalka',
                      ),
                      items: _fuelNames
                          .map(
                            (name) => DropdownMenuItem(
                              value: name,
                              child: Text(name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => refresh(() => fuel = value!),
                    ),
                    const SizedBox(height: 13),
                    DropdownButtonFormField<int>(
                      initialValue: litres,
                      decoration: const InputDecoration(
                        labelText: 'Tirada litirrada',
                      ),
                      items: _litreOptions
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text('$value L'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => refresh(() => litres = value!),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 7, left: 3),
                        child: Text(
                          'Kaydka yaalla: ${_number(stock.litres)} L  ·  Qiime: ${_money(stock.price)} / L',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    DropdownButtonFormField<String>(
                      initialValue: payment,
                      decoration: const InputDecoration(
                        labelText: 'Habka lacag-bixinta',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Caddaan',
                          child: Text('Lacag caddaan ah'),
                        ),
                        DropdownMenuItem(value: 'Amaah', child: Text('Amaah')),
                      ],
                      onChanged: (value) => refresh(() => payment = value!),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Ka noqo'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: const Text('Diiwaangeli iibka'),
              ),
            ],
          );
        },
      ),
    );
    if (saved != true) return;
    final stock = _data.stocks[fuel]!;
    if (litres > stock.litres) {
      _notify(
        'Kaydka kuma filna. Waxaa yaalla ${_number(stock.litres)} L oo keliya.',
        error: true,
      );
      return;
    }
    if (stock.price <= 0) {
      _notify('Marka hore u deji $fuel qiimaha iibka litirkiiba.', error: true);
      return;
    }
    final amount = litres * stock.price;
    final cost = litres * stock.averageCost;
    stock.litres -= litres;
    _data.activities.insert(
      0,
      Activity(
        kind: 'iib',
        title: '$fuel la iibiyay',
        fuel: fuel,
        quantity: litres.toDouble(),
        amount: amount,
        cost: cost,
        payment: payment,
        date: DateTime.now(),
      ),
    );
    setState(() {});
    if (await _saveData()) {
      _notify(
        'Iibka waa la diiwaangeliyay: ${_money(amount)} (${_number(litres.toDouble())} L).',
      );
    }
  }

  Future<void> _showPriceForm(String fuel) async {
    final stock = _data.stocks[fuel]!;
    final price = TextEditingController(
      text: stock.price == 0 ? '' : stock.price.toString(),
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Qiimaha $fuel'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Form(
            key: formKey,
            child: TextFormField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Qiimaha iibka litirkiiba',
                prefixText: 'USD ',
              ),
              validator: _validateAmount,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Ka noqo'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Kaydi qiimaha'),
          ),
        ],
      ),
    );
    if (saved == true) {
      stock.price = double.parse(price.text.trim());
      setState(() {});
      if (await _saveData()) {
        _notify('Qiimaha $fuel waa la cusboonaysiiyay.');
      }
    }
    await _disposeAfterDialog([price]);
  }

  Future<void> _showExpenseForm() async {
    final description = TextEditingController();
    final amount = TextEditingController();
    String category = 'Koronto iyo biyo';
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Diiwaangeli kharash'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: description,
                    decoration: const InputDecoration(
                      labelText: 'Faahfaahinta kharashka',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Fadlan geli faahfaahinta kharashka.'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Qaybta kharashka',
                    ),
                    items:
                        const [
                              'Koronto iyo biyo',
                              'Mushahar',
                              'Dayactir',
                              'Gaadiid',
                              'Kirada',
                              'Kale',
                            ]
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                    onChanged: (value) => refresh(() => category = value!),
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Lacagta kharashka',
                      prefixText: 'USD ',
                    ),
                    validator: _validateAmount,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Ka noqo'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Kaydi kharashka'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      final descriptionText = description.text.trim();
      final amountValue = double.parse(amount.text.trim());
      _data.activities.insert(
        0,
        Activity(
          kind: 'kharash',
          title: descriptionText,
          fuel: '',
          quantity: 0,
          amount: amountValue,
          category: category,
          date: DateTime.now(),
        ),
      );
      setState(() {});
      if (await _saveData()) {
        _notify('Kharashka waa la diiwaangeliyay.');
      }
    }
    await _disposeAfterDialog([description, amount]);
  }

  Future<void> _showStaffForm() async {
    final name = TextEditingController();
    final role = TextEditingController();
    final phone = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Shaqaale cusub'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Magaca shaqaalaha',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Fadlan geli magaca shaqaalaha.'
                      : null,
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: role,
                  decoration: const InputDecoration(
                    labelText: 'Shaqada / xilka',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Fadlan geli shaqada ama xilka.'
                      : null,
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Telefoonka (ikhtiyaari)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Ka noqo'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Kaydi shaqaalaha'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final staffName = name.text.trim();
      final staffRole = role.text.trim();
      final staffPhone = phone.text.trim();
      _data.staff.add(
        StaffMember(name: staffName, role: staffRole, phone: staffPhone),
      );
      setState(() {});
      if (await _saveData()) {
        _notify('Shaqaalaha waa la diiwaangeliyay.');
      }
    }
    await _disposeAfterDialog([name, role, phone]);
  }

  Future<void> _disposeAfterDialog(
    List<TextEditingController> controllers,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    for (final controller in controllers) {
      controller.dispose();
    }
  }

  Future<void> _confirmDeleteStaff(int index) async {
    final member = _data.staff[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ka saar shaqaalaha?'),
        content: Text('Ma hubtaa inaad ka saarayso ${member.name} liiska?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ka noqo'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ka saar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _data.staff.removeAt(index);
      setState(() {});
      if (await _saveData()) {
        _notify('Shaqaalaha waa laga saaray liiska.');
      }
    }
  }

  String? _validateAmount(String? value) {
    final amount = double.tryParse(value?.trim() ?? '');
    if (amount == null || !amount.isFinite || amount <= 0) {
      return 'Fadlan geli lacag ka weyn eber.';
    }
    return null;
  }
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _number(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(2);
}

String _money(double value) => 'USD ${value.toStringAsFixed(2)}';

String _dateLabel(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
