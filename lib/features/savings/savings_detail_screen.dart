import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/savings_repository.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/expressive_press.dart';
import '../../shared/widgets/ledger.dart';
import '../../shared/widgets/rupiah_field.dart';
import '../../shared/widgets/top_stretch_rect_tween.dart';
import 'savings_form_screen.dart';
import 'savings_hero.dart';

class SavingsDetailScreen extends ConsumerStatefulWidget {
  const SavingsDetailScreen({super.key, required this.goalId});
  final String goalId;

  static Route<void> route(String goalId) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 460),
      reverseTransitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, _, _) => SavingsDetailScreen(goalId: goalId),
      transitionsBuilder: (_, _, _, child) => child,
    );
  }

  @override
  ConsumerState<SavingsDetailScreen> createState() =>
      _SavingsDetailScreenState();
}

class _SavingsDetailScreenState extends ConsumerState<SavingsDetailScreen> {
  bool _fabOpen = false;
  final _headerHeight = _MeasuredHeight(380);
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(savingsGoalsProvider);
    final goals = goalsAsync.valueOrNull ?? [];
    final goal = goals.where((g) => g.id == widget.goalId).firstOrNull;
    final entriesAsync = ref.watch(savingsEntriesProvider(widget.goalId));
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (goal == null) {
      return Scaffold(
        appBar: AppBar(leading: const AppBarBackButton(), leadingWidth: 60),
        body: Center(
          child: goalsAsync.isLoading
              ? const CircularProgressIndicator()
              : Text(
                  'Celengan tidak ditemukan',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
        ),
      );
    }

    final entries = entriesAsync.valueOrNull ?? [];
    final saved = entries.fold<int>(0, (s, e) => s + e.amount);
    final target = goal.targetAmount;
    final remaining = (target - saved).clamp(0, target);
    final eta = _calcEta(entries, remaining, saved);

    void openEntry({required bool deposit}) {
      setState(() => _fabOpen = false);
      _showEntryDialog(context, ref, goal, deposit: deposit);
    }

    return Hero(
      tag: savingsHeroTag(goal.id),
      curve: AppMotion.emphasized,
      createRectTween: topStretchRectTween,
      flightShuttleBuilder: (context, animation, direction, from, to) {
        final scrollOffset = _scrollController.hasClients
            ? _scrollController.offset
            : 0.0;
        return _SavingsDetailSurface(
          goal: goal,
          saved: saved,
          entries: entries,
          entriesLoading: entriesAsync.isLoading,
          eta: eta,
          animation: animation,
          headerHeight: _headerHeight,
          onBack: () {},
          onEdit: () {},
          onDelete: () {},
          fabOpen: _fabOpen,
          onFabTap: () {},
          onDeposit: () {},
          onWithdraw: () {},
          initialScrollOffset: scrollOffset,
          syncScrollToAnimation: direction == HeroFlightDirection.pop,
        );
      },
      child: _SavingsDetailSurface(
        goal: goal,
        saved: saved,
        entries: entries,
        entriesLoading: entriesAsync.isLoading,
        eta: eta,
        animation: const AlwaysStoppedAnimation<double>(1),
        headerHeight: _headerHeight,
        onBack: () => Navigator.of(context).pop(),
        onEdit: () => SavingsFormScreen.show(context, goal: goal),
        onDelete: () => _deleteGoal(context, ref, goal),
        fabOpen: _fabOpen,
        onFabTap: () => setState(() => _fabOpen = !_fabOpen),
        onDeposit: () => openEntry(deposit: true),
        onWithdraw: () => openEntry(deposit: false),
        controller: _scrollController,
      ),
    );
  }

  String _calcEta(List<SavingsEntry> entries, int remaining, int saved) {
    if (remaining <= 0) return 'Target tercapai';
    if (saved <= 0 || entries.isEmpty) return 'Belum cukup data';
    final firstDate = entries
        .map((e) => e.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final days = DateTime.now().difference(firstDate).inDays.clamp(1, 36500);
    final avgPerDay = saved / days;
    if (avgPerDay <= 0) return 'Belum cukup data';
    final daysLeft = (remaining / avgPerDay).ceil();
    final etaDate = DateTime.now().add(Duration(days: daysLeft));
    return DateFormat('dd MMM yyyy', 'id_ID').format(etaDate);
  }

  Future<void> _showEntryDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal, {
    required bool deposit,
  }) async {
    final ctrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final tt = Theme.of(ctx).textTheme;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(deposit ? 'Setor' : 'Tarik', style: tt.titleLarge),
              const SizedBox(height: 12),
              RupiahField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (ok != true) return;
    final amount = int.tryParse(
      ctrl.text.replaceAll('.', '').replaceAll(',', ''),
    );
    if (amount == null || amount <= 0) return;
    await SavingsRepository(ref.read(databaseProvider)).addEntry(
      goalId: goal.id,
      amount: deposit ? amount : -amount,
      date: DateTime.now(),
    );
  }

  Future<void> _deleteGoal(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
  ) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final tt = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Hapus celengan?', style: tt.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Semua riwayat setoran juga akan dihapus.',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (ok == true) {
      await SavingsRepository(ref.read(databaseProvider)).deleteGoal(goal.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _MeasuredHeight {
  _MeasuredHeight(this.value);

  double value;
}

class _HeightProbe extends SingleChildRenderObjectWidget {
  const _HeightProbe({required this.holder, required super.child});

  final _MeasuredHeight holder;

  @override
  _RenderHeightProbe createRenderObject(BuildContext context) {
    return _RenderHeightProbe(holder);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeightProbe renderObject,
  ) {
    renderObject.holder = holder;
  }
}

class _RenderHeightProbe extends RenderProxyBox {
  _RenderHeightProbe(this.holder);

  _MeasuredHeight holder;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height.isFinite && height > 0) {
      holder.value = height;
    }
  }
}

class _SavingsDetailSurface extends StatefulWidget {
  const _SavingsDetailSurface({
    required this.goal,
    required this.saved,
    required this.entries,
    required this.entriesLoading,
    required this.eta,
    required this.animation,
    required this.headerHeight,
    required this.onBack,
    required this.onEdit,
    required this.onDelete,
    required this.fabOpen,
    required this.onFabTap,
    required this.onDeposit,
    required this.onWithdraw,
    this.controller,
    this.initialScrollOffset = 0,
    this.syncScrollToAnimation = false,
  });

  final SavingsGoal goal;
  final int saved;
  final List<SavingsEntry> entries;
  final bool entriesLoading;
  final String eta;
  final Animation<double> animation;
  final _MeasuredHeight headerHeight;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool fabOpen;
  final VoidCallback onFabTap;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;
  final ScrollController? controller;
  final double initialScrollOffset;
  final bool syncScrollToAnimation;

  @override
  State<_SavingsDetailSurface> createState() => _SavingsDetailSurfaceState();
}

class _SavingsDetailSurfaceState extends State<_SavingsDetailSurface> {
  late final ScrollController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        ScrollController(initialScrollOffset: widget.initialScrollOffset);
    if (widget.syncScrollToAnimation) {
      widget.animation.addListener(_syncScroll);
    }
  }

  @override
  void didUpdateWidget(covariant _SavingsDetailSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation ||
        oldWidget.syncScrollToAnimation != widget.syncScrollToAnimation) {
      if (oldWidget.syncScrollToAnimation) {
        oldWidget.animation.removeListener(_syncScroll);
      }
      if (widget.syncScrollToAnimation) {
        widget.animation.addListener(_syncScroll);
      }
    }
  }

  void _syncScroll() {
    if (!mounted || !_controller.hasClients) return;
    final progress = widget.animation.value.clamp(0.0, 1.0);
    final position = _controller.position;
    final target = (widget.initialScrollOffset * progress)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((position.pixels - target).abs() > 0.5) {
      _controller.jumpTo(target);
    }
  }

  @override
  void dispose() {
    if (widget.syncScrollToAnimation) {
      widget.animation.removeListener(_syncScroll);
    }
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final saved = widget.saved;
    final entries = widget.entries;
    final entriesLoading = widget.entriesLoading;
    final eta = widget.eta;
    final animation = widget.animation;
    final headerHeight = widget.headerHeight;
    final fabOpen = widget.fabOpen;
    final cs = Theme.of(context).colorScheme;
    final overlayStyle = cs.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnimatedBuilder(
      animation: animation,
      child: _SavingsDetailBody(
        goal: goal,
        entries: entries,
        entriesLoading: entriesLoading,
        eta: eta,
      ),
      builder: (context, body) {
        final progress = animation.value.clamp(0.0, 1.0);
        final isAtRest = progress >= 0.999;
        final radius = lerpDouble(AppShapes.largeIncreased, 0, progress)!;
        final backgroundColor = Color.lerp(
          cs.surfaceContainerLow,
          cs.surface,
          progress,
        )!;
        final topInset = MediaQuery.paddingOf(context).top;
        final topSpace = (topInset + kToolbarHeight + 4) * progress;
        final horizontalPadding = 16 * progress;
        final contentT = const Interval(
          0.28,
          0.88,
          curve: AppMotion.emphasized,
        ).transform(progress);
        final contentOffset = lerpDouble(18, 0, contentT)!;
        final chromeT = const Interval(
          0.55,
          1,
          curve: AppMotion.emphasized,
        ).transform(progress);

        final Widget header = isAtRest
            ? _HeightProbe(
                holder: headerHeight,
                child: SavingsHeroContent(
                  goal: goal,
                  saved: saved,
                  progress: 1,
                ),
              )
            : SizedBox(
                height: lerpDouble(106, headerHeight.value, progress)!,
                child: SavingsHeroContent(
                  goal: goal,
                  saved: saved,
                  progress: progress,
                ),
              );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Material(
            color: backgroundColor,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ListView(
                  controller: _controller,
                  physics: progress < 1
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    SizedBox(height: topSpace),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      child: header,
                    ),
                    const SizedBox(height: 12),
                    Opacity(
                      opacity: contentT,
                      child: Transform.translate(
                        offset: Offset(0, contentOffset),
                        child: body,
                      ),
                    ),
                  ],
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Opacity(
                    opacity: chromeT,
                    child: SafeArea(
                      bottom: false,
                      child: SizedBox(
                        height: kToolbarHeight,
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Kembali',
                              icon: const Icon(Icons.arrow_back_rounded),
                              onPressed: widget.onBack,
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Edit celengan',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: widget.onEdit,
                            ),
                            IconButton(
                              tooltip: 'Hapus celengan',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: widget.onDelete,
                            ),
                            const SizedBox(width: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 16 + MediaQuery.paddingOf(context).bottom,
                  child: Opacity(
                    opacity: chromeT,
                    child: _SavingsFab(
                      open: fabOpen,
                      onTap: widget.onFabTap,
                      onDeposit: widget.onDeposit,
                      onWithdraw: widget.onWithdraw,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SavingsDetailBody extends StatelessWidget {
  const _SavingsDetailBody({
    required this.goal,
    required this.entries,
    required this.entriesLoading,
    required this.eta,
  });

  final SavingsGoal goal;
  final List<SavingsEntry> entries;
  final bool entriesLoading;
  final String eta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppShapes.large),
                    ),
                    child: Icon(
                      Icons.schedule_rounded,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Perkiraan tercapai', style: tt.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          eta,
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        if (goal.deadline != null)
                          Text(
                            'Tenggat: ${DateFormat('dd MMM yyyy', 'id_ID').format(goal.deadline!)}',
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: LedgerSectionTitle('Riwayat'),
        ),
        if (entriesLoading && entries.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'Belum ada setoran.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          )
        else
          ...entries.map((e) {
            final isDeposit = e.amount >= 0;
            final color = AppColors.readableAccent(
              isDeposit ? AppColors.income : AppColors.expense,
              Theme.of(context).brightness,
            );
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 3,
              ),
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppShapes.medium),
                ),
                child: Icon(
                  isDeposit
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: color,
                  size: 20,
                ),
              ),
              title: Text(
                '${isDeposit ? '+' : '-'}${CurrencyFormat.idr(e.amount.abs())}',
                style: tt.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(DateFormat('dd MMM yyyy', 'id_ID').format(e.date)),
            );
          }),
      ],
    );
  }
}

class _SavingsFab extends StatelessWidget {
  const _SavingsFab({
    required this.open,
    required this.onTap,
    required this.onDeposit,
    required this.onWithdraw,
  });

  final bool open;
  final VoidCallback onTap;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AnimatedSlide(
          duration: const Duration(milliseconds: 200),
          curve: AppMotion.emphasized,
          offset: open ? Offset.zero : const Offset(0, 0.15),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: open ? 1 : 0,
            child: IgnorePointer(
              ignoring: !open,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _FabAction(
                    label: 'Tarik',
                    icon: Icons.remove,
                    onTap: onWithdraw,
                  ),
                  const SizedBox(height: 2),
                  _FabAction(label: 'Setor', icon: Icons.add, onTap: onDeposit),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
        FloatingActionButton(
          heroTag: null,
          elevation: 0,
          shape: MaterialShapeBorder(
            shape: open ? MaterialShapes.circle : MaterialShapes.square,
            side: BorderSide.none,
          ),
          onPressed: onTap,
          child: AnimatedRotation(
            turns: open ? 0.125 : 0,
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
            child: const Icon(Icons.add_rounded),
          ),
        ),
      ],
    );
  }
}

class _FabAction extends StatelessWidget {
  const _FabAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: cs.surfaceContainerHigh,
          shape: StadiumBorder(
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(label, style: tt.labelLarge),
          ),
        ),
        const SizedBox(width: 8),
        ExpressivePress(
          haptic: true,
          pressedScale: 0.96,
          child: FloatingActionButton.small(
            heroTag: null,
            elevation: 0,
            backgroundColor: cs.secondaryContainer,
            foregroundColor: cs.onSecondaryContainer,
            shape: MaterialShapeBorder(
              shape: MaterialShapes.circle,
              side: BorderSide.none,
            ),
            onPressed: onTap,
            child: Icon(icon),
          ),
        ),
      ],
    );
  }
}
