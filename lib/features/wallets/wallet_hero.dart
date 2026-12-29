import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../data/database/app_database.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/top_stretch_rect_tween.dart';

String walletHeroTag(String walletId) => 'wallet-$walletId';

class WalletHero extends StatelessWidget {
  const WalletHero({
    super.key,
    required this.wallet,
    required this.balance,
    required this.progress,
    this.onTap,
  });
  final Wallet wallet;
  final int balance;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Hero(
    tag: walletHeroTag(wallet.id),
    curve: AppMotion.emphasized,
    createRectTween: topStretchRectTween,
    flightShuttleBuilder: (_, animation, _, _, _) => WalletHeroContent(
      wallet: wallet,
      balance: balance,
      progress: animation.value,
    ),
    child: WalletHeroContent(
      wallet: wallet,
      balance: balance,
      progress: progress,
      onTap: onTap,
    ),
  );
}

class WalletHeroContent extends StatelessWidget {
  const WalletHeroContent({
    super.key,
    required this.wallet,
    required this.balance,
    required this.progress,
    this.onTap,
  });
  final Wallet wallet;
  final int balance;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          lerpDouble(AppShapes.largeIncreased, AppShapes.extraLarge, t)!,
        ),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: .45)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.lerp(
            const EdgeInsets.fromLTRB(16, 10, 8, 10),
            const EdgeInsets.all(20),
            t,
          )!,
          child: Row(
            children: [
              Container(
                width: lerpDouble(48, 56, t),
                height: lerpDouble(48, 56, t),
                decoration: BoxDecoration(
                  color: Color(wallet.color),
                  borderRadius: BorderRadius.circular(AppShapes.large),
                ),
                child: Icon(
                  AppIcons.resolve(wallet.icon),
                  color: Colors.white,
                  size: lerpDouble(22, 26, t),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      wallet.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      CurrencyFormat.idr(balance),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
