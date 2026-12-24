import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/utils/rupiah_input_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/savings_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/icon_color_picker.dart';
import '../../shared/widgets/rupiah_field.dart';
import 'voice_command_parser.dart';

Future<void> _popThenShowSnack(BuildContext context, String message) async {
  final route = ModalRoute.of(context);
  final messenger = ScaffoldMessenger.of(context);
  Navigator.of(context).pop();
  if (route != null) await route.completed;
  if (!messenger.mounted) return;
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

class VoiceInputScreen extends ConsumerStatefulWidget {
  const VoiceInputScreen({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const VoiceInputScreen()));
  }

  @override
  ConsumerState<VoiceInputScreen> createState() => _VoiceInputScreenState();
}

class _VoiceInputScreenState extends ConsumerState<VoiceInputScreen>
    with SingleTickerProviderStateMixin {
  final _speech = SpeechToText();
  final _textCtrl = TextEditingController();
  late final AnimationController _pulseCtrl;
  bool _speechInitialized = false;
  bool _listening = false;
  bool _analyzing = false;
  String? _speechNotice;
  VoiceParseResult? _result;
  int _analysisVersion = 0;

  static const _examples = <String>[
    'Saya hari ini beli ayam 10rb jam 12 siang di deket rumah',
    'Terima gaji 5 juta pakai BCA',
    'Transfer 100rb dari BCA ke Cash',
    'Tambah dompet GoPay saldo 100rb',
    'Buat celengan liburan target 5 juta',
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _speech.cancel();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      setState(() => _listening = false);
      _pulseCtrl.stop();
      await _speech.stop();
      if (_textCtrl.text.trim().isNotEmpty) _analyze();
      return;
    }

    if (!_speechInitialized) {
      try {
        final available = await _speech.initialize(
          onStatus: _onSpeechStatus,
          onError: _onSpeechError,
          options: [SpeechToText.androidNoBluetooth],
        );
        _speechInitialized = available;
        if (!available) {
          if (mounted) {
            setState(() {
              _speechNotice = 'Pengenalan suara perangkat belum tersedia atau izin mikrofon ditolak. Kamu tetap bisa mengetik perintah di bawah.';
            });
          }
          return;
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _speechNotice = 'Mikrofon tidak dapat diakses. Periksa izin aplikasi atau ketik perintah langsung.';
          });
        }
        return;
      }
    }
    if (!mounted) return;

    setState(() {
      _listening = true;
      _speechNotice = null;
      _result = null;
    });
    _pulseCtrl.repeat();

    try {
      await _speech.listen(
        onResult: _onSpeechResult,
        listenOptions: SpeechListenOptions(
          localeId: 'id_ID',
          onDevice: true,
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: true,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _speechNotice = 'Gagal memulai pengenalan suara lokal. Coba lagi atau ketik perintah.';
      });
      _pulseCtrl.stop();
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    setState(() {
      _textCtrl.text = result.recognizedWords;
      _textCtrl.selection = TextSelection.collapsed(
        offset: _textCtrl.text.length,
      );
    });
    if (result.finalResult) {
      _finishListening(analyze: true);
    }
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    if ((status == 'done' || status == 'notListening') && _listening) {
      _finishListening(analyze: _textCtrl.text.trim().isNotEmpty);
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    final message = error.errorMsg;
    String notice;
    if (message.contains('permission')) {
      notice = 'Izin mikrofon ditolak. Aktifkan izin mikrofon atau ketik perintah langsung.';
    } else if (message.contains('language')) {
      notice = 'Bahasa Indonesia belum tersedia untuk pengenalan suara lokal di perangkat ini. Gunakan input teks sementara.';
    } else if (message.contains('no_match') ||
        message.contains('speech_timeout')) {
      notice =
          'Suara belum terdengar jelas. Coba ucapkan lebih dekat ke mikrofon.';
    } else {
      notice =
          'Pengenalan suara lokal gagal. Kamu tetap bisa mengetik perintah.';
    }
    _finishListening(analyze: false);
    setState(() => _speechNotice = notice);
  }

  void _finishListening({required bool analyze}) {
    if (!mounted) return;
    _pulseCtrl.stop();
    setState(() => _listening = false);
    if (analyze) _analyze();
  }

  void _useExample(String example) {
    _textCtrl.text = example;
    _textCtrl.selection = TextSelection.collapsed(offset: example.length);
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final categories = ref.read(categoriesProvider).valueOrNull ?? [];
    setState(() {
      _speechNotice = null;
      _result = VoiceCommandParser.parse(
        example,
        walletNames: wallets.map((w) => w.name).toList(),
        categoryNames: categories.map((c) => c.name).toList(),
      );
      _analysisVersion++;
      _analyzing = false;
    });
  }

  void _analyze() {
    FocusManager.instance.primaryFocus?.unfocus();
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      setState(
        () => _speechNotice = 'Ucapkan atau ketik perintah terlebih dahulu.',
      );
      return;
    }
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    final categories = ref.read(categoriesProvider).valueOrNull ?? [];
    setState(() {
      _analyzing = true;
      _speechNotice = null;
    });
    final parsed = VoiceCommandParser.parse(
      text,
      walletNames: wallets.map((w) => w.name).toList(),
      categoryNames: categories.map((c) => c.name).toList(),
    );
    setState(() {
      _result = parsed;
      _analysisVersion++;
      _analyzing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final result = _result;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarBackButton(),
        leadingWidth: 60,
        title: const Text('Voice Input'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const SizedBox(height: 12),
          Center(
            child: _MicOrb(
              listening: _listening,
              pulse: _pulseCtrl,
              onTap: _toggleListening,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                _listening ? 'Mendengarkan...' : 'Ketuk mikrofon lalu bicara',
                key: ValueKey(_listening),
                style: tt.titleSmall?.copyWith(
                  color: _listening ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Diproses di perangkat',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          if (_speechNotice != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.error.withValues(alpha: 0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: cs.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _speechNotice!,
                      style: tt.bodySmall?.copyWith(color: cs.onErrorContainer),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _textCtrl,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Hasil suara / perintah',
                    hintText:
                        'Contoh: beli ayam 10rb jam 12 siang di dekat rumah',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    suffixIcon: _textCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus',
                            onPressed: () => setState(() {
                              _textCtrl.clear();
                              _result = null;
                            }),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                FilledButton(
                  onPressed: _analyzing ? null : _analyze,
                  child: const Text('Analisis Perintah'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Contoh perintah', style: tt.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final example in _examples)
                ActionChip(
                  label: Text(
                    example,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () => _useExample(example),
                ),
            ],
          ),
          if (result != null) ...[
            const SizedBox(height: 22),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: _buildResult(
                result,
                wallets,
                categories,
                key: ValueKey('result-$_analysisVersion'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResult(
    VoiceParseResult result,
    List<Wallet> wallets,
    List<Category> categories, {
    Key? key,
  }) {
    if (result.kind == VoiceCommandKind.unknown) {
      return _UnknownResultCard(
        key: key,
        message: result.message ?? 'Perintah belum bisa dipahami.',
      );
    }
    if (result.kind == VoiceCommandKind.transaction) {
      return TransactionReviewCard(
        key: key,
        draft: result.transaction!,
        wallets: wallets,
        categories: categories,
      );
    }
    if (result.kind == VoiceCommandKind.wallet) {
      return WalletReviewCard(key: key, draft: result.wallet!);
    }
    return SavingsReviewCard(key: key, draft: result.savings!);
  }
}

class _MicOrb extends StatelessWidget {
  const _MicOrb({
    required this.listening,
    required this.pulse,
    required this.onTap,
  });

  final bool listening;
  final AnimationController pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 172,
      height: 172,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (listening)
            AnimatedBuilder(
              animation: pulse,
              builder: (_, _) => CustomPaint(
                size: const Size(172, 172),
                painter: _PulsePainter(pulse.value, cs.primary),
              ),
            ),
          GestureDetector(
            onTap: onTap,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              scale: listening ? 1.04 : 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: listening ? cs.error : cs.primary,
                ),
                child: Icon(
                  listening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: listening ? cs.onError : cs.onPrimary,
                  size: 36,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final progress = (value + i / 3) % 1;
      final radius = 44 + progress * 42;
      final opacity = (1 - progress) * 0.25;
      final paint = Paint()..color = color.withValues(alpha: opacity);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) {
    return oldDelegate.value != value || oldDelegate.color != color;
  }
}

class _ResultCardShell extends StatelessWidget {
  const _ResultCardShell({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: iconColor.withValues(alpha: 0.14),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: tt.titleMedium),
                    Text(
                      subtitle,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                'Perlu dicek',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _UnknownResultCard extends StatelessWidget {
  const _UnknownResultCard({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.errorContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.error.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, color: cs.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum bisa diproses',
                  style: tt.titleSmall?.copyWith(color: cs.onErrorContainer),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: tt.bodySmall?.copyWith(color: cs.onErrorContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String? _resolveWalletId(
  String? hint,
  List<Wallet> wallets, {
  String? excludeId,
}) {
  final available = wallets.where((w) => w.id != excludeId).toList();
  if (available.isEmpty) return null;
  if (hint != null && hint.trim().isNotEmpty) {
    final h = hint.trim().toLowerCase();
    final exact = available.where((w) => w.name.toLowerCase() == h).firstOrNull;
    if (exact != null) return exact.id;
    final partial = available.where((w) {
      final n = w.name.toLowerCase();
      return n.contains(h) || h.contains(n);
    }).firstOrNull;
    if (partial != null) return partial.id;
  }
  return available.first.id;
}

int _parseRupiah(String text) {
  return int.tryParse(text.replaceAll('.', '').replaceAll(',', '').trim()) ?? 0;
}

class TransactionReviewCard extends ConsumerStatefulWidget {
  const TransactionReviewCard({
    super.key,
    required this.draft,
    required this.wallets,
    required this.categories,
  });

  final VoiceTransactionDraft draft;
  final List<Wallet> wallets;
  final List<Category> categories;

  @override
  ConsumerState<TransactionReviewCard> createState() =>
      _TransactionReviewCardState();
}

class _TransactionReviewCardState extends ConsumerState<TransactionReviewCard> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _amountCtrl;
  late String _type;
  late DateTime _date;
  String? _walletId;
  String? _toWalletId;
  String? _categoryId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _type = draft.type;
    _titleCtrl = TextEditingController(text: draft.title);
    _noteCtrl = TextEditingController(text: draft.note);
    _amountCtrl = TextEditingController(
      text: RupiahInputFormatter.format(draft.amount.toString()),
    );
    _date = draft.date;
    _walletId = _resolveWalletId(draft.walletHint, widget.wallets);
    _toWalletId = _type == 'transfer'
        ? _resolveWalletId(
            draft.toWalletHint,
            widget.wallets,
            excludeId: _walletId,
          )
        : null;
    _categoryId = _resolveCategory(draft.categoryHint, _type);
  }

  @override
  void didUpdateWidget(covariant TransactionReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _walletId ??= _resolveWalletId(widget.draft.walletHint, widget.wallets);
    if (_type == 'transfer' && _toWalletId == null) {
      _toWalletId = _resolveWalletId(
        widget.draft.toWalletHint,
        widget.wallets,
        excludeId: _walletId,
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  String? _resolveCategory(String? hint, String type) {
    if (type == 'transfer') return null;
    final filtered = widget.categories.where((c) => c.type == type).toList();
    if (filtered.isEmpty) return null;
    if (hint != null && hint.trim().isNotEmpty) {
      final h = hint.trim().toLowerCase();
      final match = filtered
          .where((c) => c.name.toLowerCase() == h)
          .firstOrNull;
      if (match != null) return match.id;
    }
    return null;
  }

  void _changeType(String type) {
    if (_type == type) return;
    setState(() {
      _type = type;
      _categoryId = null;
      if (type != 'transfer') {
        _toWalletId = null;
      } else {
        final fallback = widget.wallets
            .where((w) => w.id != _walletId)
            .firstOrNull;
        _toWalletId = fallback?.id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final filteredCategories = _type == 'transfer'
        ? <Category>[]
        : widget.categories.where((c) => c.type == _type).toList();
    if (_walletId == null && widget.wallets.isNotEmpty) {
      _walletId = widget.wallets.first.id;
    }
    if (_type == 'transfer' && _walletId != null) {
      final validTo = widget.wallets.any(
        (w) => w.id == _toWalletId && w.id != _walletId,
      );
      if (!validTo) {
        _toWalletId = widget.wallets
            .where((w) => w.id != _walletId)
            .firstOrNull
            ?.id;
      }
    }
    if (_categoryId != null &&
        filteredCategories.every((c) => c.id != _categoryId)) {
      _categoryId = null;
    }

    final accent = switch (_type) {
      'income' => const Color(0xFF1B6B3A),
      'transfer' => cs.primary,
      _ => const Color(0xFFBA1A1A),
    };
    final title = switch (_type) {
      'income' => 'Dana Masuk',
      'transfer' => 'Transfer',
      _ => 'Dana Keluar',
    };

    return _ResultCardShell(
      icon: switch (_type) {
        'income' => Icons.south_west_rounded,
        'transfer' => Icons.swap_horiz_rounded,
        _ => Icons.north_east_rounded,
      },
      iconColor: accent,
      title: title,
      subtitle: 'Transaksi dari perintah suara',
      children: [
        Text('Jenis transaksi', style: tt.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in const [
              (value: 'expense', label: 'Dana Keluar'),
              (value: 'income', label: 'Dana Masuk'),
              (value: 'transfer', label: 'Transfer'),
            ])
              ChoiceChip(
                label: Text(option.label),
                selected: _type == option.value,
                onSelected: (_) => _changeType(option.value),
              ),
          ],
        ),
        const SizedBox(height: 14),
        RupiahField(
          controller: _amountCtrl,
          style: tt.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: accent,
          ),
          decoration: const InputDecoration(
            labelText: 'Nominal (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Judul'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _noteCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
        ),
        const SizedBox(height: 12),
        _LabeledDropdown<String>(
          label: _type == 'transfer' ? 'Dari dompet' : 'Dompet',
          value: _walletId,
          items: [
            for (final wallet in widget.wallets)
              DropdownMenuItem(
                value: wallet.id,
                child: Row(
                  children: [
                    Icon(
                      AppIcons.resolve(wallet.icon),
                      size: 18,
                      color: Color(wallet.color),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(wallet.name, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (value) => setState(() {
            _walletId = value;
            if (_toWalletId == value) {
              _toWalletId = widget.wallets
                  .where((w) => w.id != value)
                  .firstOrNull
                  ?.id;
            }
          }),
        ),
        const SizedBox(height: 12),
        if (_type == 'transfer') ...[
          _LabeledDropdown<String>(
            label: 'Ke dompet',
            value: _toWalletId,
            items: [
              for (final wallet in widget.wallets.where(
                (w) => w.id != _walletId,
              ))
                DropdownMenuItem(
                  value: wallet.id,
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.resolve(wallet.icon),
                        size: 18,
                        color: Color(wallet.color),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          wallet.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _toWalletId = value),
          ),
        ] else ...[
          _LabeledDropdown<String>(
            label: 'Kategori',
            value: _categoryId,
            items: [
              for (final category in filteredCategories)
                DropdownMenuItem(
                  value: category.id,
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.resolve(category.icon),
                        size: 18,
                        color: Color(category.color),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          category.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _categoryId = value),
          ),
        ],
        const SizedBox(height: 4),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.schedule_rounded, color: cs.onSurfaceVariant),
          title: const Text('Tanggal & waktu'),
          subtitle: Text(
            DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(_date),
          ),
          trailing: Icon(
            Icons.calendar_today_rounded,
            size: 20,
            color: cs.onSurfaceVariant,
          ),
          onTap: _pickDateTime,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_saving ? 'Menyimpan...' : 'Simpan Transaksi'),
        ),
      ],
    );
  }

  Future<void> _pickDateTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (!mounted) return;
    setState(() {
      _date = DateTime(
        d.year,
        d.month,
        d.day,
        t?.hour ?? _date.hour,
        t?.minute ?? _date.minute,
      );
    });
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final amount = _parseRupiah(_amountCtrl.text);
    if (title.isEmpty) {
      _snack('Judul wajib diisi');
      return;
    }
    if (amount <= 0) {
      _snack('Nominal harus lebih dari 0');
      return;
    }
    if (_walletId == null) {
      _snack('Pilih dompet terlebih dahulu');
      return;
    }
    if (_type == 'transfer' &&
        (_toWalletId == null || _toWalletId == _walletId)) {
      _snack('Pilih dompet tujuan yang berbeda');
      return;
    }
    setState(() => _saving = true);
    await TransactionRepository(ref.read(databaseProvider)).create(
      type: _type,
      title: title,
      amount: amount,
      walletId: _walletId!,
      toWalletId: _type == 'transfer' ? _toWalletId : null,
      categoryId: _type == 'transfer' ? null : _categoryId,
      date: _date,
      note: _noteCtrl.text.trim(),
    );
    if (!mounted) return;
    await _showSaved('Transaksi berhasil disimpan');
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showSaved(String message) {
    return _popThenShowSnack(context, message);
  }
}

class WalletReviewCard extends ConsumerStatefulWidget {
  const WalletReviewCard({super.key, required this.draft});

  final VoiceWalletDraft draft;

  @override
  ConsumerState<WalletReviewCard> createState() => _WalletReviewCardState();
}

class _WalletReviewCardState extends ConsumerState<WalletReviewCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late String _icon;
  late int _color;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.draft.name);
    _balanceCtrl = TextEditingController(
      text: RupiahInputFormatter.format(widget.draft.initialBalance.toString()),
    );
    _icon = AppIcons.canonicalKey(widget.draft.iconKey);
    _color = widget.draft.color;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ResultCardShell(
      icon: AppIcons.resolve(_icon),
      iconColor: Color(_color),
      title: 'Dompet Baru',
      subtitle: 'Dompet dari perintah suara',
      children: [
        TextFormField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nama dompet'),
        ),
        const SizedBox(height: 12),
        RupiahField(
          controller: _balanceCtrl,
          decoration: const InputDecoration(
            labelText: 'Saldo awal (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        const SizedBox(height: 20),
        IconColorPicker(
          icon: _icon,
          color: _color,
          onIconChanged: (icon) => setState(() => _icon = icon),
          onColorChanged: (color) => setState(() => _color = color),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_saving ? 'Menyimpan...' : 'Simpan Dompet'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama dompet wajib diisi')));
      return;
    }
    setState(() => _saving = true);
    await WalletRepository(ref.read(databaseProvider)).create(
      name: name,
      icon: _icon,
      color: _color,
      initialBalance: _parseRupiah(_balanceCtrl.text),
    );
    if (!mounted) return;
    await _popThenShowSnack(context, 'Dompet berhasil dibuat');
  }
}

class SavingsReviewCard extends ConsumerStatefulWidget {
  const SavingsReviewCard({super.key, required this.draft});

  final VoiceSavingsDraft draft;

  @override
  ConsumerState<SavingsReviewCard> createState() => _SavingsReviewCardState();
}

class _SavingsReviewCardState extends ConsumerState<SavingsReviewCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _purposeCtrl;
  late final TextEditingController _targetCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.draft.name);
    _purposeCtrl = TextEditingController(text: widget.draft.purpose);
    _targetCtrl = TextEditingController(
      text: RupiahInputFormatter.format(widget.draft.targetAmount.toString()),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _purposeCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ResultCardShell(
      icon: Icons.savings_outlined,
      iconColor: const Color(0xFF006A60),
      title: 'Celengan Baru',
      subtitle: 'Celengan dari perintah suara',
      children: [
        TextFormField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nama celengan'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _purposeCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Tujuan / deskripsi'),
        ),
        const SizedBox(height: 12),
        RupiahField(
          controller: _targetCtrl,
          decoration: const InputDecoration(
            labelText: 'Target nominal (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_saving ? 'Menyimpan...' : 'Simpan Celengan'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final target = _parseRupiah(_targetCtrl.text);
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama celengan wajib diisi')),
      );
      return;
    }
    if (target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Target harus lebih dari 0')),
      );
      return;
    }
    setState(() => _saving = true);
    await SavingsRepository(ref.read(databaseProvider)).createGoal(
      name: name,
      purpose: _purposeCtrl.text.trim(),
      targetAmount: target,
    );
    if (!mounted) return;
    await _popThenShowSnack(context, 'Celengan berhasil dibuat');
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final validValue = items.any((item) => item.value == value) ? value : null;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: validValue,
          isExpanded: true,
          hint: Text(
            'Pilih $label',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
          items: items,
          onChanged: onChanged,
          borderRadius: BorderRadius.circular(16),
          dropdownColor: cs.surfaceContainerHigh,
        ),
      ),
    );
  }
}
