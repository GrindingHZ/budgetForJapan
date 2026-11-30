import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/settings/presentation/screens/my_accounts_screen.dart';

import '../../support/harness.dart';

void main() {
  appTest('BR-OWN-02 My accounts: add a name, refuse a duplicate, remove it', (
    tester,
    app,
  ) async {
    await app.pump(tester, const MyAccountsScreen());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my-accounts-empty')), findsOneWidget);

    await tester.tap(find.byKey(const Key('my-account-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'TNG EWALLET');
    await tester.tap(find.byKey(const Key('sheet-save')));
    await tester.pumpAndSettle();
    expect(find.text('TNG EWALLET'), findsOneWidget);
    final row = await app.db.select(app.db.myAccounts).getSingle();
    expect(row.counterpartyKey, 'tng ewallet');
    expect(row.syncState, 'dirty');
    final outbox = await app.db.select(app.db.syncOutbox).getSingle();
    expect(outbox.entity, 'my_account');

    await tester.tap(find.byKey(const Key('my-account-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tng ewallet');
    await tester.tap(find.byKey(const Key('sheet-save')));
    await tester.pumpAndSettle();
    expect(find.text('That name is already in My accounts.'), findsOneWidget);
    expect(await app.db.select(app.db.myAccounts).get(), hasLength(1));

    await tester.tap(find.byKey(Key('my-account-remove-${row.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Removed TNG EWALLET'), findsOneWidget);
    expect(find.byKey(const Key('my-accounts-empty')), findsOneWidget);
    final deleted = await app.db.select(app.db.myAccounts).getSingle();
    expect(deleted.deletedAt, isNotNull);
  });

  appTest('Settings opens My accounts and Categories (no placeholders)', (
    tester,
    app,
  ) async {
    await app.pumpRouter(tester, location: '/settings/my-accounts');
    await tester.pumpAndSettle();
    expect(find.byType(MyAccountsScreen), findsOneWidget);
    expect(find.text('This part of BoLui is still being built.'), findsNothing);
  });
}
