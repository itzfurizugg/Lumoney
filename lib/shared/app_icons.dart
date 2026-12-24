import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

class AppIconChoice {
  const AppIconChoice(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

class AppIcons {
  AppIcons._();

  static const choices = <AppIconChoice>[
    AppIconChoice('wallet', 'Dompet', CupertinoIcons.creditcard),
    AppIconChoice('cash', 'Tunai', CupertinoIcons.money_dollar),
    AppIconChoice('bank', 'Bank', CupertinoIcons.briefcase),
    AppIconChoice('chart', 'Investasi', CupertinoIcons.chart_bar),
    AppIconChoice('food', 'Makanan', CupertinoIcons.cart),
    AppIconChoice('transport', 'Transportasi', CupertinoIcons.car),
    AppIconChoice('shopping', 'Belanja', CupertinoIcons.bag),
    AppIconChoice('bill', 'Tagihan', CupertinoIcons.doc_text),
    AppIconChoice('entertainment', 'Hiburan', CupertinoIcons.gamecontroller),
    AppIconChoice('health', 'Kesehatan', CupertinoIcons.heart),
    AppIconChoice('education', 'Pendidikan', CupertinoIcons.book),
    AppIconChoice('salary', 'Gaji', CupertinoIcons.money_dollar_circle),
    AppIconChoice('bonus', 'Bonus', CupertinoIcons.gift),
    AppIconChoice('home', 'Rumah', CupertinoIcons.house),
    AppIconChoice('phone', 'Pulsa & Internet', CupertinoIcons.phone),
    AppIconChoice('travel', 'Liburan', CupertinoIcons.airplane),
    AppIconChoice('pet', 'Hewan', CupertinoIcons.paw),
    AppIconChoice('music', 'Musik', CupertinoIcons.music_note),
    AppIconChoice('camera', 'Kamera', CupertinoIcons.camera),
    AppIconChoice('work', 'Pekerjaan', CupertinoIcons.briefcase),
    AppIconChoice('savings', 'Tabungan', CupertinoIcons.archivebox),
    AppIconChoice('tag', 'Lainnya', CupertinoIcons.tag),
    AppIconChoice('star', 'Favorit', CupertinoIcons.star),
    AppIconChoice('sparkles', 'Spesial', CupertinoIcons.sparkles),
    AppIconChoice('bolt', 'Listrik', CupertinoIcons.bolt),
    AppIconChoice('package', 'Paket', CupertinoIcons.cube_box),
    AppIconChoice('ticket', 'Tiket', CupertinoIcons.ticket),
    AppIconChoice('film', 'Film', CupertinoIcons.film),
  ];

  static final Map<String, AppIconChoice> _byKey = {
    for (final choice in choices) choice.key: choice,
  };

  static const Map<String, String> _legacyKeys = {
    'account_balance_wallet': 'wallet',
    'payments': 'cash',
    'account_balance': 'bank',
    'category': 'tag',
    'savings': 'savings',
    'restaurant': 'food',
    'directions_bus': 'transport',
    'shopping_bag': 'shopping',
    'receipt_long': 'bill',
    'movie': 'entertainment',
    'medical_services': 'health',
    'school': 'education',
  };

  static String canonicalKey(String key) {
    if (_byKey.containsKey(key)) return key;
    return _legacyKeys[key] ?? 'tag';
  }

  static IconData resolve(String key) {
    return _byKey[canonicalKey(key)]!.icon;
  }
}

class AppPalette {
  AppPalette._();

  static const colors = <int>[
    0xFF1565C0,
    0xFF2E7D32,
    0xFF00897B,
    0xFFEF6C00,
    0xFF6A1B9A,
    0xFFC62828,
    0xFF455A64,
    0xFFD81B60,
    0xFF3949AB,
    0xFF795548,
    0xFF00838F,
    0xFFF9A825,
  ];
}
