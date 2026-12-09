// L05 — RevenueCat/Supabase identity sync.
//
// `RevenueCatService` wraps the `purchases_flutter` platform channel, which
// cannot be driven from a plain `flutter test` VM without a platform-channel
// mock (none exists in this codebase). These tests therefore cover only the
// pure guard logic in `syncIdentity` that runs BEFORE any native call —
// exactly the logic that stands between "not yet initialized" and either an
// avoidable native call or a null-check crash inside `identifyUser` (which
// dereferences `_customerInfo!` after `Purchases.logIn`).
//
// What this does NOT verify, and what remains real-device/TestFlight
// evidence per docs/MVP_LAUNCH_PLAN.md's QA gates table ("Authentication",
// "Account isolation", "Purchases" rows): that a live sign-in actually calls
// `Purchases.logIn` with the right id, that RevenueCat's dashboard shows the
// linked identity, and that restoring purchases after an account switch
// does not hand one account's entitlement to another.
//
// `RevenueCatService.instance` is a process-wide singleton with no reset
// hook, so these tests deliberately never call `initialize()` (which would
// attempt a real `Purchases.configure` platform call) and do not assume
// isolation from any other test in the same run.

import 'package:flutter_test/flutter_test.dart';
import 'package:antarmarg/core/services/revenuecat_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RevenueCatService.syncIdentity — guards before native calls', () {
    test('null userId is a no-op and does not throw before initialize()', () async {
      await RevenueCatService.instance.syncIdentity(null);
    });

    test('empty-string userId is a no-op and does not throw before initialize()', () async {
      await RevenueCatService.instance.syncIdentity('');
    });

    test(
      'a real userId before initialize() completes without throwing '
      '(queued internally rather than reaching Purchases.logIn)',
      () async {
        final service = RevenueCatService.instance;
        expect(service.isInitialized, isFalse,
            reason:
                'This service is never initialized in this test file; if a '
                'prior test in this run somehow initialized the real SDK, '
                'this assumption — and the point of this test — no longer '
                'holds.');
        await service.syncIdentity('user-before-initialize');
      },
    );

    test('isAnonymous/getAppUserId report a safe default before initialize()', () async {
      final service = RevenueCatService.instance;
      expect(await service.isAnonymous(), isTrue);
      expect(await service.getAppUserId(), isNull);
    });
  });
}
