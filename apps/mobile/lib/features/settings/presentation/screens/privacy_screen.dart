import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';

/// Settings → Privacy notice (BR-PRV-06, PDPA): what is uploaded (BR-PRV-01),
/// what stays on the phone (BR-PRV-02), who sees what (BR-PRV-03/04), AI
/// (BR-AIG-02, BR-INS-02), security (BR-PRV-05), consent and deletion
/// (BR-ACC-08).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = SakuColors.of(context);
    Widget section(String title, List<Widget> children, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.only(top: SakuSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: SakuType.title),
          const SizedBox(height: SakuSpace.s),
          ...children,
        ],
      ),
    );
    Widget body(String text) => Text(text, style: SakuType.body);
    Widget bullet(String text) => Padding(
      padding: const EdgeInsets.only(bottom: SakuSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, right: SakuSpace.s),
            child: Icon(Icons.circle, size: 6, color: c.muted),
          ),
          Expanded(child: body(text)),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsPrivacy)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SakuSpace.m,
          SakuSpace.s,
          SakuSpace.m,
          SakuSpace.xl,
        ),
        children: [
          Text(
            l.privacyIntro,
            key: const Key('privacy-intro'),
            style: SakuType.body.copyWith(color: c.muted),
          ),
          section(l.privacyUploadedTitle, key: const Key('privacy-uploaded'), [
            body(l.privacyUploadedIntro),
            const SizedBox(height: SakuSpace.s),
            bullet(l.consentPayments),
            bullet(l.consentCategories),
            bullet(l.consentSettings),
            bullet(l.privacyUploadedSocial),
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
            const SizedBox(height: SakuSpace.s),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                key: const Key('privacy-open-account'),
                onPressed: () => context.push(Routes.account),
                child: Text(l.privacyOpenAccount),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
