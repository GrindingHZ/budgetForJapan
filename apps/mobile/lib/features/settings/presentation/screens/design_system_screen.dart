import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/amount_input.dart';
import '../../../../core/widgets/ui/ui.dart';

/// Developer options → Design system: every component of
/// core/widgets/ui in light or dark, for review and screenshots.
/// Sample copy is developer-only and stays out of the ARB file.
class DesignSystemScreen extends StatefulWidget {
  const DesignSystemScreen({super.key});

  @override
  State<DesignSystemScreen> createState() => _DesignSystemScreenState();
}

enum _Trade { spent, received }

enum _Period { w1, m1, m3, y1, all }

class _DesignSystemScreenState extends State<DesignSystemScreen> {
  bool? _dark;
  _Trade _trade = _Trade.spent;
  _Period _period = _Period.m1;
  String _amount = '12.50';
  bool _promo = true;
  bool _toggle = true;
  bool _agree = false;
  int _nav = 0;
  bool _navStatus = true;
  int? _column;
  int? _scrub;
  int _hint = 0;

  static const _chart = <double>[
    12, 14, 13, 17, 16, 19, 18, 22, 21, 20, 24, 23, 27, 26, 25, 29, 31, //
    30, 28, 32, 35, 33, 36, 38,
  ];

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    final l = context.l10n;
    return Theme(
      data: dark ? AppTheme.dark() : AppTheme.light(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(l.developerDesignSystem),
            actions: [
              Icon(
                dark ? PhosphorIconsFill.moon : PhosphorIconsRegular.sun,
                size: AppSize.iconM - 4,
              ),
              Switch(
                key: const Key('design-dark-switch'),
                value: dark,
                onChanged: (v) => setState(() => _dark = v),
              ),
              const SizedBox(width: AppSpace.s8),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpace.s48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._brand(context),
                ..._colours(context),
                ..._type(context),
                ..._buttons(context),
                ..._bars(context),
                ..._forms(context),
                ..._lists(context),
                ..._cards(context),
                ..._amounts(context),
                ..._steps(context),
                ..._feedback(context),
                ..._charts(context),
                ..._illustrations(context),
                const SectionHeader(title: 'Navigation island'),
                AppNavigationBar(
                  selectedIndex: _nav,
                  status: _navStatus
                      ? AppNavStatus(
                          label: '2 payments to check',
                          actionLabel: 'Check',
                          onTap: () => setState(() => _navStatus = false),
                        )
                      : null,
                  onSelected: (i) => setState(() => _nav = i),
                  items: const [
                    AppNavItem(
                      icon: PhosphorIconsRegular.house,
                      selectedIcon: PhosphorIconsFill.house,
                      label: 'Home',
                    ),
                    AppNavItem(
                      icon: PhosphorIconsRegular.receipt,
                      selectedIcon: PhosphorIconsFill.receipt,
                      label: 'Activity',
                    ),
                    AppNavItem(
                      icon: PhosphorIconsRegular.chartPieSlice,
                      selectedIcon: PhosphorIconsFill.chartPieSlice,
                      label: 'Plan',
                    ),
                    AppNavItem(
                      icon: PhosphorIconsRegular.usersThree,
                      selectedIcon: PhosphorIconsFill.usersThree,
                      label: 'Social',
                    ),
                    AppNavItem(
                      icon: PhosphorIconsRegular.userCircle,
                      selectedIcon: PhosphorIconsFill.userCircle,
                      label: 'Me',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _charts(BuildContext context) {
    final c = context.colors;
    const months = ['Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov'];
    const spent = [2133.8, 1971.4, 2255.6, 2052.6, 2772.2, 2410.0];
    return [
      const SectionHeader(title: 'Charts'),
      _pad(
        ColumnChart(
          values: spent,
          labels: months,
          valueLabel: (i) => 'RM ${spent[i].toStringAsFixed(2)}',
          emphasis: months.length - 1,
          selected: _column,
          onSelected: (i) => setState(() => _column = i),
        ),
      ),
      const SizedBox(height: AppSpace.s24),
      _pad(
        Row(
          children: [
            Expanded(
              child: Text('Needs', style: AppText.label1.copyWith(color: c.fg)),
            ),
            const ChangeLabel(percent: 12, up: true),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s8),
      _pad(
        MeterBar(value: 1569, max: 2250, target: 2250 * 0.9, color: c.needs),
      ),
      const SizedBox(height: AppSpace.s24),
      _pad(
        SegmentedBar(
          total: 4500,
          targets: const [2250, 3600],
          segments: [
            BarSegment(value: 1569, color: c.needs, label: 'Needs'),
            BarSegment(value: 734, color: c.wants, label: 'Wants'),
            BarSegment(value: 600, color: c.savings, label: 'Saved'),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s24),
      _pad(
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final (value, max, color) in [
              (1569.0, 2250.0, c.needs),
              (1500.0, 1350.0, c.wants),
              (600.0, null, c.savings),
            ])
              DonutRing(
                value: value,
                max: max,
                color: color,
                size: 52,
                center: max == null
                    ? null
                    : Text(
                        '${(value / max * 100).floor()}%',
                        style: AppText.money(
                          AppText.caption,
                        ).copyWith(color: c.fg),
                      ),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s24),
      Center(
        child: SplitDonut(
          size: 160,
          stroke: 16,
          total: 4500,
          targets: const [2250, 3600],
          segments: [
            BarSegment(value: 1569, color: c.needs, label: 'Needs'),
            BarSegment(value: 734, color: c.wants, label: 'Wants'),
            BarSegment(value: 600, color: c.savings, label: 'Saved'),
          ],
          center: Text(
            'RM 4,500',
            style: AppText.money(AppText.headline).copyWith(color: c.fg),
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s24),
      _pad(
        TapHint(
          key: ValueKey(_hint),
          active: true,
          child: SegmentedTabs<int>(
            compact: true,
            segments: const {0: 'Left to spend', 1: 'Spent this month'},
            selected: 0,
            onChanged: (_) => setState(() => _hint++),
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s32),
    ];
  }

  List<Widget> _illustrations(BuildContext context) {
    final c = context.colors;
    return [
      SectionHeader(
        title: 'Illustrations',
        actionLabel: _navStatus ? 'Hide status' : 'Show status',
        onAction: () => setState(() => _navStatus = !_navStatus),
      ),
      _pad(
        Wrap(
          spacing: AppSpace.s12,
          runSpacing: AppSpace.s12,
          children: [
            for (final i in BoLuiIllustration.values)
              SizedBox(
                width: i.isWide ? 152 : 72,
                child: Column(
                  children: [
                    Illustration(i, size: 72),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      i.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: c.fgMuted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s24),
    ];
  }

  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: child,
  );

  List<Widget> _brand(BuildContext context) {
    final c = context.colors;
    return [
      const SectionHeader(title: 'Brand'),
      _pad(
        Row(
          children: [
            const BoLuiLogo(),
            const Spacer(),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: LightSpectrum.green60,
                borderRadius: BorderRadius.circular(AppRadius.r16),
              ),
              alignment: Alignment.center,
              child: const BoLuiMark(
                size: 36,
                color: Colors.white,
                optical: true,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            BoLuiMark(size: 24, color: c.fg),
          ],
        ),
      ),
    ];
  }

  List<Widget> _colours(BuildContext context) {
    final c = context.colors;
    final roles = <String, Color>{
      'bg': c.bg,
      'bgAlternate': c.bgAlternate,
      'bgSecondary': c.bgSecondary,
      'bgPrimary': c.bgPrimary,
      'bgPrimaryWash': c.bgPrimaryWash,
      'bgPrimaryDisabled': c.bgPrimaryDisabled,
      'bgInverse': c.bgInverse,
      'fg': c.fg,
      'fgMuted': c.fgMuted,
      'fgPrimary': c.fgPrimary,
      'fgPositive': c.fgPositive,
      'fgNegative': c.fgNegative,
      'fgWarning': c.fgWarning,
      'line': c.line,
      'lineHeavy': c.lineHeavy,
      'needs': c.needs,
      'wants': c.wants,
      'savings': c.savings,
    };
    const greens = [
      LightSpectrum.green0,
      LightSpectrum.green5,
      LightSpectrum.green10,
      LightSpectrum.green15,
      LightSpectrum.green20,
      LightSpectrum.green30,
      LightSpectrum.green40,
      LightSpectrum.green50,
      LightSpectrum.green60,
      LightSpectrum.green70,
      LightSpectrum.green80,
      LightSpectrum.green90,
      LightSpectrum.green100,
    ];
    return [
      const SectionHeader(title: 'Colour roles'),
      _pad(
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final MapEntry(:key, :value) in roles.entries)
              SizedBox(
                width: 104,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: value,
                        borderRadius: BorderRadius.circular(AppRadius.r8),
                        border: Border.all(color: c.line),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    // Breaks only between the words of a camelCase name.
                    Text(
                      key.replaceAllMapped(
                        RegExp('(?<=[a-z])(?=[A-Z])'),
                        (_) => '\u200B',
                      ),
                      style: AppText.legal.copyWith(color: c.fgMuted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s16),
      _pad(
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r8),
          child: Row(
            children: [
              for (final g in greens)
                Expanded(child: Container(height: 32, color: g)),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _type(BuildContext context) {
    final c = context.colors;
    const styles = <String, TextStyle>{
      'display3 40': AppText.display3,
      'title1 28': AppText.title1,
      'title2 28': AppText.title2,
      'title3 20': AppText.title3,
      'title4 20': AppText.title4,
      'headline 16': AppText.headline,
      'body 16': AppText.body,
      'label1 14': AppText.label1,
      'label2 14': AppText.label2,
      'caption 13': AppText.caption,
      'legal 13': AppText.legal,
    };
    return [
      const SectionHeader(title: 'Type'),
      for (final MapEntry(:key, :value) in styles.entries)
        _pad(Text(key, style: value.copyWith(color: c.fg))),
      _pad(
        Text('RM 1,234.50', style: AppText.amountLarge.copyWith(color: c.fg)),
      ),
    ];
  }

  List<Widget> _buttons(BuildContext context) => [
    const SectionHeader(title: 'Buttons'),
    _pad(
      Column(
        children: [
          PrimaryButton(label: 'Review order', onPressed: () {}),
          const SizedBox(height: AppSpace.s12),
          const PrimaryButton(label: 'Continue', onPressed: null),
          const SizedBox(height: AppSpace.s12),
          PrimaryButton(label: 'Saving', loading: true, onPressed: () {}),
          const SizedBox(height: AppSpace.s12),
          SecondaryButton(label: 'Add payment', onPressed: () {}),
          const SizedBox(height: AppSpace.s12),
          SecondaryButton(
            label: 'Not a payment',
            destructive: true,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpace.s12),
          ButtonPair(
            primary: PrimaryButton(label: 'Save', onPressed: () {}),
            secondary: SecondaryButton(label: 'Share', onPressed: () {}),
          ),
          const SizedBox(height: AppSpace.s12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TertiaryButton(label: 'Go back', onPressed: () {}),
              PrimaryButton(
                label: 'Small',
                compact: true,
                expand: false,
                icon: PhosphorIconsBold.plus,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    ),
  ];

  List<Widget> _bars(BuildContext context) => [
    const SectionHeader(title: 'Top bars'),
    AppTopBar(
      nav: TopBarNav.back,
      onNav: () {},
      action: TopBarPill(label: 'One-time', dropdown: true, onTap: () {}),
    ),
    AppTopBar(
      nav: TopBarNav.close,
      onNav: () {},
      leading: const BoLuiMark(size: 28),
    ),
    AppTopBar(nav: TopBarNav.close, onNav: () {}, title: 'Payment'),
    TopSearchBar(
      hint: 'Search shop or note',
      onSearch: () {},
      leading: TopBarIcon(
        icon: PhosphorIconsRegular.squaresFour,
        tooltip: 'Apps',
        onPressed: () {},
      ),
      actions: [
        TopBarIcon(
          icon: PhosphorIconsRegular.gift,
          tooltip: 'Invite',
          onPressed: () {},
        ),
        TopBarIcon(
          icon: PhosphorIconsRegular.bell,
          tooltip: 'Notifications',
          badgeCount: 3,
          onPressed: () {},
        ),
      ],
    ),
  ];

  List<Widget> _forms(BuildContext context) {
    final c = context.colors;
    return [
      const SectionHeader(title: 'Flow screen'),
      _pad(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FlowHeader(
              title: 'Create your account',
              body: 'Use the email you check most. We send a code to it.',
            ),
            const SizedBox(height: AppSpace.s24),
            const AppTextField(
              label: 'Email',
              hint: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: AppSpace.s16),
            const AppTextField(
              label: 'Amount',
              prefix: Text('RM'),
              helper: 'Up to two decimals.',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpace.s16),
            const AppTextField(
              label: 'Shop',
              error: 'Enter a shop name.',
              suffix: Icon(PhosphorIconsRegular.storefront),
            ),
            const SizedBox(height: AppSpace.s24),
            Text(
              'Enter the 6-digit code',
              style: AppText.label1.copyWith(color: c.fg),
            ),
            const SizedBox(height: AppSpace.s8),
            const CodeInput(autofocus: false),
            const SizedBox(height: AppSpace.s16),
            ResendCodePill(onResend: () {}),
            const SizedBox(height: AppSpace.s8),
            Center(
              child: TertiaryButton(label: 'Go back', onPressed: () {}),
            ),
            CheckboxListTile(
              value: _agree,
              onChanged: (v) => setState(() => _agree = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                'I agree to the Terms and Privacy notice.',
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
            ),
            PrimaryButton(label: 'Submit', onPressed: _agree ? () {} : null),
          ],
        ),
      ),
    ];
  }

  List<Widget> _lists(BuildContext context) {
    final c = context.colors;
    return [
      SectionHeader(
        title: 'Payments',
        actionLabel: 'View all',
        onAction: () {},
      ),
      ListCell.navigation(
        media: const IconCircle(PhosphorIconsRegular.forkKnife),
        title: 'Nasi lemak',
        description: 'Food · Today 12:40',
        value: 'RM 12.50',
        onTap: () {},
      ),
      ListCell(
        media: IconCircle.category(
          PhosphorIconsRegular.bus,
          tint: colorFromHex('#1F6FE0'),
        ),
        title: 'Rapid KL',
        description: 'Transport',
        value: '+ RM 3.20',
        valueColor: c.fgPositive,
        valueDetail: 'Refund',
        onTap: () {},
      ),
      ListCell(
        media: const IconCircle(PhosphorIconsRegular.chartLineUp),
        title: 'Spending trend',
        description: 'Last 24 days',
        end: const Sparkline(values: _chart),
      ),
      ListCell.toggle(
        media: const IconCircle(PhosphorIconsRegular.bellRinging),
        title: 'Payment alerts',
        description: 'Ask me to check each new payment',
        value: _toggle,
        onChanged: (v) => setState(() => _toggle = v),
      ),
      ListCell.destructive(
        media: const IconCircle(PhosphorIconsRegular.trash),
        title: 'Delete all data',
        onTap: () {},
      ),
      const SkeletonListCell(),
    ];
  }

  List<Widget> _cards(BuildContext context) {
    final c = context.colors;
    return [
      const SectionHeader(title: 'Cards'),
      _pad(
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmountHeader(
                label: 'Spent this month',
                amount: _scrub == null
                    ? 'RM 1,638.20'
                    : 'RM ${(_chart[_scrub!] * 43).toStringAsFixed(2)}',
                delta: 'RM 120.40 (7.9%) vs last month',
                deltaPositive: false,
                trailing: CircleIconButton(
                  icon: PhosphorIconsRegular.caretUp,
                  tooltip: 'Collapse',
                  onPressed: () {},
                ),
              ),
              const SizedBox(height: AppSpace.s16),
              LineChart(
                values: _chart,
                onScrub: (i) => setState(() => _scrub = i),
              ),
              const SizedBox(height: AppSpace.s12),
              PeriodChips<_Period>(
                periods: const {
                  _Period.w1: '1W',
                  _Period.m1: '1M',
                  _Period.m3: '3M',
                  _Period.y1: '1Y',
                  _Period.all: 'All',
                },
                selected: _period,
                onChanged: (p) => setState(() => _period = p),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s12),
      if (_promo)
        _pad(
          PromoCard(
            illustration: BoLuiIllustration.invite,
            title: 'Invite a friend',
            body: 'Compare spending with friends you trust.',
            actionLabel: 'Invite',
            onAction: () {},
            onDismiss: () => setState(() => _promo = false),
          ),
        ),
      const SizedBox(height: AppSpace.s12),
      _pad(
        AppCard(
          style: AppCardStyle.filled,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Filled card on bgAlternate',
                  style: AppText.body.copyWith(color: c.fg),
                ),
              ),
              const StatusPill(label: 'On track', tone: StatusTone.positive),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _amounts(BuildContext context) {
    final c = context.colors;
    return [
      const SectionHeader(title: 'Amount entry'),
      Center(
        child: SegmentedTabs<_Trade>(
          segments: const {_Trade.spent: 'Spent', _Trade.received: 'Received'},
          selected: _trade,
          onChanged: (t) => setState(() => _trade = t),
        ),
      ),
      const SizedBox(height: AppSpace.s24),
      _pad(
        SizedBox(
          height: 96,
          child: Center(
            child: BigAmount(amount: _amount, currency: 'RM', showCursor: true),
          ),
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIconsRegular.pencilSimpleLine,
            size: AppSize.iconS,
            color: c.fgMuted,
          ),
          const SizedBox(width: AppSpace.s6),
          Text(
            'Added by hand',
            style: AppText.label2.copyWith(color: c.fgMuted),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.s16),
      _pad(
        NumberPad(
          onKey: (k) => setState(() => _amount = AmountInput.press(_amount, k)),
        ),
      ),
    ];
  }

  List<Widget> _steps(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    return [
      const SectionHeader(title: 'Stepper'),
      _pad(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Complete account setup',
              style: AppText.title3.copyWith(color: c.fg),
            ),
            const SizedBox(height: AppSpace.s4),
            MetaLine(text: l.uiApproxMinutes(2)),
            const SizedBox(height: AppSpace.s24),
            const AppStepper(
              steps: [
                AppStep(
                  title: 'Verify email',
                  description: 'Done',
                  state: AppStepState.done,
                ),
                AppStep(
                  title: 'Allow notification access',
                  description: 'So BoLui can read payments',
                  state: AppStepState.current,
                ),
                AppStep(title: 'Pick payment apps', state: AppStepState.todo),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _feedback(BuildContext context) => [
    const SectionHeader(title: 'Feedback'),
    _pad(
      const Wrap(
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: [
          StatusPill(label: 'Neutral'),
          StatusPill(
            label: 'Suggested',
            tone: StatusTone.primary,
            icon: PhosphorIconsFill.sparkle,
          ),
          StatusPill(label: 'Saved', tone: StatusTone.positive),
          StatusPill(label: 'Over by RM 200', tone: StatusTone.negative),
          StatusPill(label: 'Close to limit', tone: StatusTone.warning),
        ],
      ),
    ),
    const SizedBox(height: AppSpace.s16),
    _pad(
      ButtonPair(
        primary: SecondaryButton(
          label: 'Toast',
          compact: true,
          onPressed: () => showToast(
            context,
            'Payment saved',
            actionLabel: 'Undo',
            icon: PhosphorIconsFill.checkCircle,
          ),
        ),
        secondary: SecondaryButton(
          label: 'Sheet',
          compact: true,
          onPressed: () => showAppBottomSheet<void>(
            context: context,
            title: 'Pick a category',
            builder: (_) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListCell(
                  media: const IconCircle(PhosphorIconsRegular.forkKnife),
                  title: 'Food',
                  onTap: () => Navigator.pop(context),
                ),
                ListCell(
                  media: const IconCircle(PhosphorIconsRegular.bus),
                  title: 'Transport',
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: AppSpace.s16),
    for (final status in const [
      ProgressStatus('Deleting your data', detail: 'Deleting from the server'),
      ProgressStatus(
        'Adding sample payments',
        detail: 'Adding payments… 420 of 1,380',
        fraction: 420 / 1380,
      ),
    ]) ...[
      _pad(
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: context.colors.line),
              borderRadius: BorderRadius.circular(AppRadius.r16),
            ),
            child: SizedBox(
              height: 200,
              child: BlockingProgressView(status: status),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s12),
    ],
    const SizedBox(height: AppSpace.s8),
    _pad(
      SecondaryButton(
        key: const Key('ds-blocking-progress'),
        label: 'Blocking progress',
        compact: true,
        onPressed: () {
          final status = ValueNotifier(
            const ProgressStatus('Working', detail: 'Step 1 of 2'),
          );
          runWithBlockingProgress<void>(
            context,
            status: status,
            task: () async {
              await Future<void>.delayed(const Duration(seconds: 1));
              status.value = const ProgressStatus(
                'Working',
                detail: 'Step 2 of 2',
                fraction: 0.6,
              );
              await Future<void>.delayed(const Duration(seconds: 1));
            },
          ).whenComplete(status.dispose);
        },
      ),
    ),
    EmptyState(
      illustration: BoLuiIllustration.history,
      title: 'No payments yet',
      body: 'Payments you make with your bank or e-wallet show up here.',
      actionLabel: 'Add payment',
      onAction: () {},
    ),
    _pad(
      const Row(
        children: [
          Skeleton.circle(size: 48),
          SizedBox(width: AppSpace.s12),
          Expanded(child: Skeleton(height: 48, radius: AppRadius.r12)),
        ],
      ),
    ),
  ];
}
