import 'package:flutter_test/flutter_test.dart';

import 'package:lumoney/features/voice/voice_command_parser.dart';

void main() {
  final now = DateTime(2026, 12, 24, 9, 30);

  test('parses example expense with title, note, category, and time', () {
    final result = VoiceCommandParser.parse(
      'saya hari ini beli ayam 10rb jam 12 siang di deket rumah',
      now: now,
    );

    expect(result.kind, VoiceCommandKind.transaction);
    final tx = result.transaction!;
    expect(tx.type, 'expense');
    expect(tx.amount, 10000);
    expect(tx.title, 'Ayam');
    expect(tx.note, 'Dekat rumah');
    expect(tx.categoryHint, 'Makanan');
    expect(tx.date, DateTime(2026, 12, 24, 12, 0));
  });

  test('parses income with wallet hint', () {
    final result = VoiceCommandParser.parse(
      'terima gaji 5 juta pakai BCA',
      now: now,
      walletNames: const ['BCA', 'Cash'],
    );

    expect(result.kind, VoiceCommandKind.transaction);
    final tx = result.transaction!;
    expect(tx.type, 'income');
    expect(tx.amount, 5000000);
    expect(tx.title, 'Gaji');
    expect(tx.categoryHint, 'Gaji');
    expect(tx.walletHint, 'BCA');
  });

  test('parses transfer between wallets', () {
    final result = VoiceCommandParser.parse(
      'transfer 100rb dari BCA ke Cash',
      now: now,
      walletNames: const ['BCA', 'Cash'],
    );

    expect(result.kind, VoiceCommandKind.transaction);
    final tx = result.transaction!;
    expect(tx.type, 'transfer');
    expect(tx.amount, 100000);
    expect(tx.title, 'Transfer');
    expect(tx.walletHint, 'BCA');
    expect(tx.toWalletHint, 'Cash');
  });

  test('parses wallet creation with saldo', () {
    final result = VoiceCommandParser.parse(
      'Tambah dompet GoPay saldo 100rb',
      now: now,
    );

    expect(result.kind, VoiceCommandKind.wallet);
    final wallet = result.wallet!;
    expect(wallet.name, 'GoPay');
    expect(wallet.initialBalance, 100000);
    expect(wallet.iconKey, 'wallet');
  });

  test('parses savings goal creation', () {
    final result = VoiceCommandParser.parse(
      'Buat celengan liburan target 5 juta',
      now: now,
    );

    expect(result.kind, VoiceCommandKind.savings);
    final savings = result.savings!;
    expect(savings.name, 'Liburan');
    expect(savings.targetAmount, 5000000);
  });

  test('parses Indonesian number words', () {
    final result = VoiceCommandParser.parse(
      'tadi makan siang tiga puluh lima ribu pakai cash',
      now: now,
      walletNames: const ['Cash'],
    );

    expect(result.kind, VoiceCommandKind.transaction);
    final tx = result.transaction!;
    expect(tx.amount, 35000);
    expect(tx.title, 'Makan siang');
    expect(tx.walletHint, 'Cash');
  });
}
