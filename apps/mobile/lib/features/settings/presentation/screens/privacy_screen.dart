import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings → Privacy notice (BR-PRV-06, PDPA): what is uploaded (BR-PRV-01),
/// what stays on the phone (BR-PRV-02), who sees what (BR-PRV-03/04), AI
/// (BR-AIG-02, BR-INS-02), security (BR-PRV-05), consent and deletion
/// (BR-ACC-08).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    Widget pad(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: child,
    );
    Widget body(String text) =>
        pad(Text(text, style: AppText.body.copyWith(color: c.fgMuted)));
    Widget section(String title, List<Widget> children, {Key? key}) => Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title),
        ...children,
      ],
    );
    // Not a ListCell: these lines must never be cut short.
    Widget item(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s8,
      ),
      child: Row(
        children: [
          IconCircle(icon),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: c.fg)),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s40),
        children: [
          LargeTitle(l.settingsPrivacy),
          pad(
            Text(
              l.privacyIntro,
              key: const Key('privacy-intro'),
              style: AppText.body.copyWith(color: c.fgMuted),
            ),
          ),
          section(l.privacyUploadedTitle, key: const Key('privacy-uploaded'), [
            body(l.privacyUploadedIntro),
            const SizedBox(height: AppSpace.s8),
            item(PhosphorIconsRegular.receipt, l.consentPayments),
            item(PhosphorIconsRegular.squaresFour, l.consentCategories),
            item(PhosphorIconsRegular.slidersHorizontal, l.consentSettings),
            item(PhosphorIconsRegular.users, l.privacyUploadedSocial),
          ]),
          section(l.privacyStaysTitle, key: const Key('privacy-stays'), [
            body(l.consentStays),
          ]),
          section(l.privacyWhoTitle, [body(l.privacyWhoBody)]),
          section(l.privacyAiTitle, [body(l.privacyAiBody)]),
          section(l.privacySecurityTitle, [body(l.privacySecurityBody)]),
          section(l.privacyConsentTitle, [body(l.privacyConsentBody)]),
          section(l.privacyDeleteTitle, key: const Key('privacy-delete'), [
            body(l.privacyDeleteBody),
            const SizedBox(height: AppSpace.s16),
            pad(
              Align(
                alignment: Alignment.centerLeft,
                child: SecondaryButton(
                  key: const Key('privacy-open-account'),
                  label: l.privacyOpenAccount,
                  compact: true,
                  expand: false,
                  onPressed: () => context.push(Routes.account),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
