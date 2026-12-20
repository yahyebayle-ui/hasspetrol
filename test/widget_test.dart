import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:pms/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'test-user', email: 'test@hasspetrol.com'),
    );
    firestore = FakeFirebaseFirestore(authObject: auth.authForFakeFirestore);
  });

  testWidgets('waxay furtaa bogga hore ee Af-Soomaaliga', (tester) async {
    await tester.pumpWidget(HassPetrolApp(auth: auth, firestore: firestore));
    await tester.pumpAndSettle();

    expect(find.text('HASS PETROL'), findsOneWidget);
    expect(find.text('Soo dhawoow, HASS Petrol'), findsOneWidget);
    expect(find.text('Iibka maanta'), findsOneWidget);
  });

  testWidgets('shaashadda gelitaanku waxay ku qoran tahay Af-Soomaali', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SignInPage(auth: MockFirebaseAuth())),
    );

    expect(find.text('Gal'), findsOneWidget);
    expect(find.text('Iimaylka'), findsOneWidget);
    expect(find.text('Akoon ma lihid? Samee mid cusub'), findsOneWidget);
  });

  testWidgets('shidaalka la iibiyo kaydka ayaa laga jaraa', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(HassPetrolApp(auth: auth, firestore: firestore));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shidaal soo geli'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '0.8');
    await tester.tap(find.text('Kaydi shidaalka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Maamulka Shidaalka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Beddel qiimaha').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1.2');
    await tester.tap(find.text('Kaydi qiimaha'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iibka', skipOffstage: false).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iib cusub'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diiwaangeli iibka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Maamulka Shidaalka'));
    await tester.pumpAndSettle();
    expect(find.text('49 L'), findsOneWidget);

    final savedBusiness = await firestore
        .collection('businesses')
        .doc('test-user')
        .get();
    expect(savedBusiness.data()?['payload'], isNotNull);
  });
}
