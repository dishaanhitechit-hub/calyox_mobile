import 'dart:io';

import 'package:clayox_mobile/core/authentication/auth_controller.dart';
import 'package:clayox_mobile/core/authentication/me.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/documents.dart';
import 'support/fake_server.dart';

void main() {
  late FakeServer server;

  setUp(() {
    server = FakeServer();
    addDocuments(server);
  });

  Map<String, Object?> draft({int rowVersion = 5, int revision = 1}) =>
      requisition(
        doc: document(
          status: 'DRAFT',
          revision: revision,
          rowVersion: rowVersion,
          actions: ['edit', 'submit', 'cancel'],
        ),
      );

  Future<void> openDraft(WidgetTester tester) async {
    server.routes['GET /api/requisitions/d1'] = (_) => ok(draft());
    server.routes['GET /api/approvals/tasks'] = (_) => page([]);
    await tester.pumpSignedIn(server);
    await tester.open('Documents');
    await tester.open('REQUISITION/d1');
  }

  group('list', () {
    testWidgets('the tabs follow the rights of the person', (tester) async {
      server.routes['GET /api/permissions/mine'] = (_) => ok(permissions());
      await tester.pumpSignedIn(server);
      await tester.open('Documents');
      expect(find.text('REQUISITION/d1'), findsOneWidget);
      expect(find.text('Requisitions'), findsNothing);
      expect(find.text('Requisition'), findsNothing);
    });

    testWidgets('filters are sent to the server', (tester) async {
      await tester.pumpSignedIn(server);
      await tester.open('Documents');
      await tester.open('Requisitions');
      await tester.open('Status');
      await tester.open('Fully ordered');
      await tester.open('Created by me');
      final sent = server.last('GET /api/requisitions').queryParameters;
      expect(sent['status'], 'FULLY_CONVERTED');
      expect(sent['mine'], true);
      expect(sent.containsKey('priority'), isFalse);
    });

    testWidgets('nothing of one company shows in the next', (tester) async {
      server.routes['GET /api/auth/me'] = (_) =>
          ok(me(companies: [company('a'), company('b')]));
      final store = MemoryStore(token: server.savedRefreshToken())
        ..company = {'user_id': 'u1', 'id': 'a', 'code': 'A', 'name': 'A'};
      final scope = await tester.pumpApp(server, store);
      await tester.open('Projects');
      expect(find.text('Project 1'), findsOneWidget);
      await tester.open('Documents');
      expect(find.text('REQUISITION/d1'), findsOneWidget);
      // The other company cannot be loaded, so its lists must stay empty.
      server.routes['GET /api/documents'] = offline;
      server.routes['GET /api/projects'] = offline;
      await scope
          .read(authControllerProvider.notifier)
          .selectCompany(const CompanyRef(id: 'b', code: 'B', name: 'b'));
      await tester.pumpAndSettle();
      expect(find.text('REQUISITION/d1'), findsNothing);
      await tester.open('Projects');
      expect(find.text('Project 1'), findsNothing);
    });
  });

  testWidgets('home offers a new requisition only with the right', (
    tester,
  ) async {
    final allowed = server.routes['GET /api/permissions/mine']!;
    server.routes['GET /api/permissions/mine'] = (_) => ok(permissions());
    await tester.pumpSignedIn(server);
    expect(find.text('Add requisition'), findsNothing);

    server.routes['GET /api/permissions/mine'] = allowed;
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.open('Add requisition');
    expect(find.byType(TextFormField), findsWidgets);
  });

  group('details', () {
    testWidgets('submitting sends the version that was on the page', (
      tester,
    ) async {
      server.routes['POST /api/requisitions/d1/submit'] = (_) =>
          failure(409, 'CONFLICT', message: 'This was changed.');
      await openDraft(tester);
      await tester.open('Send for approval');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(server.last('POST /api/requisitions/d1/submit').data, {
        'row_version': 5,
      });
      expect(find.text('Reload'), findsOneWidget);
    });

    testWidgets('missing fields are named', (tester) async {
      server.routes['POST /api/requisitions/d1/submit'] = (_) => failure(
        422,
        'VALIDATION_ERROR',
        fields: {
          'items': ['Add at least one item.'],
          'required_date': ['This field is required.'],
        },
      );
      await openDraft(tester);
      await tester.open('Send for approval');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Items: Add at least one item.\n'
          'Required date: This field is required.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('timeline, approval rounds and revisions', (tester) async {
      await openDraft(tester);
      await tester.open('Approval');
      expect(find.text('Round 1'), findsOneWidget);
      expect(find.text('“Reduce to 90”'), findsOneWidget);
      await tester.open('History');
      expect(find.text('Created · 2 changes'), findsOneWidget);
      await tester.open('Revisions');
      await tester.open('Revision 2');
      expect(find.text('Items 1 › Quantity'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      expect(find.textContaining('hidden'), findsNothing);
    });

    testWidgets('a purchase order can be read', (tester) async {
      await tester.pumpSignedIn(server);
      await tester.open('Documents');
      await tester.open('Purchase orders');
      await tester.open('PURCHASE_ORDER/o1');
      expect(find.text('Shree Cement (S1)'), findsOneWidget);
      await tester.open('REQ/1');
      expect(find.text('Cement'), findsWidgets);
    });

    testWidgets('no access says so', (tester) async {
      server.routes['GET /api/requisitions/d1'] = (_) =>
          failure(403, 'PERMISSION_DENIED', message: 'Not allowed.');
      await tester.pumpSignedIn(server);
      await tester.open('Documents');
      await tester.open('REQUISITION/d1');
      expect(find.text('No access'), findsOneWidget);
    });
  });

  group('files', () {
    testWidgets('only people who may edit can add', (tester) async {
      await tester.pumpSignedIn(server);
      await tester.open('Documents');
      await tester.open('REQUISITION/d1');
      await tester.open('Files');
      expect(find.text('bill.pdf'), findsOneWidget);
      expect(find.text('Add a file'), findsNothing);
    });

    testWidgets('a photo is added and a file opened', (tester) async {
      final folder = Directory.systemTemp.createTempSync();
      addTearDown(() => folder.deleteSync(recursive: true));
      final photo = File('${folder.path}/x.jpg')..writeAsBytesSync([1, 2, 3]);
      final files = FakeFiles()..photo = (path: photo.path, name: 'Photo.jpg');
      server.routes['POST /api/documents/d1/attachments'] = (_) =>
          ok(attachment());
      server.routes['GET /api/documents/d1/attachments/f1'] = (_) =>
          (status: 200, body: [1, 2, 3]);
      server.routes['GET /api/requisitions/d1'] = (_) => ok(draft());
      await tester.pumpSignedIn(server, files: files);
      await tester.open('Documents');
      await tester.open('REQUISITION/d1');
      await tester.open('Files');
      await tester.tap(find.text('Add a file'));
      await tester.pumpAndSettle();
      // Reading a real file needs real time.
      await tester.runAsync(() async {
        await tester.tap(find.text('Take a photo'));
        await tester.pump(const Duration(seconds: 1));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      final sent = server.last('POST /api/documents/d1/attachments').data;
      expect((sent as FormData).files.single.value.filename, 'Photo.jpg');
      expect(find.text('Photo.jpg added.'), findsOneWidget);
      await tester.open('bill.pdf');
      expect(files.opened, ['bill.pdf']);
    });
  });

  group('requisition form', () {
    setUp(() {
      Reply choices(List<Map<String, Object?>> items) => page(items);
      server.routes.addAll({
        'GET /api/products': (_) => choices([
          {
            'id': 'cement',
            'name': 'Cement',
            'code': 'CEMENT',
            'unit_id': 'bag',
            'unit_code': 'BAG',
            'gst_rate': '18.00',
          },
        ]),
        'GET /api/cost-centres': (_) => choices([
          {'id': 'c1', 'name': 'Civil', 'code': 'CIV'},
        ]),
      });
    });

    Future<void> fillNew(WidgetTester tester) async {
      await tester.pumpSignedIn(server);
      await tester.open('Documents');
      await tester.open('Requisition');
      await tester.open('Project');
      // Only projects where this person may create one.
      expect(find.text('Project 2'), findsNothing);
      await tester.open('Project 1');
      await tester.open('Add item');
      await tester.open('Product');
      await tester.open('Cement');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '1,080.5');
      await tester.enterText(fields.at(1), '380');
      await tester.pump();
      expect(find.text('Estimate with GST: 4,84,496.2'), findsOneWidget);
      final add = find.byType(FilledButton);
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
    }

    testWidgets('a double tap and a retry make one document', (tester) async {
      server.routes['GET /api/requisitions/d1'] = (_) => ok(draft());
      var tries = 0;
      server.routes['POST /api/requisitions'] = (request) async {
        if (tries++ == 0) return offline(request);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return ok(draft());
      };
      await fillNew(tester);
      await tester.open('Save draft');
      expect(find.textContaining('Cannot reach the server'), findsOneWidget);
      final save = find.text('Save draft');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final sent = server.requests
          .where((item) => item.method == 'POST')
          .where((item) => item.path == '/api/requisitions')
          .toList();
      expect(sent, hasLength(2));
      final keys = {for (final item in sent) item.headers['Idempotency-Key']};
      expect(keys.single, matches(r'^[0-9a-f]{32}$'));
      // Numbers are sent as text, and no totals at all.
      expect((sent.last.data as Map)['items'], [
        {
          'id': null,
          'product_id': 'cement',
          'unit_id': 'bag',
          'quantity': '1080.5',
          'est_unit_price': '380',
          'tax_rate': '18',
          'description': null,
          'specification': null,
        },
      ]);
      expect(find.text('REQUISITION/d1 was saved.'), findsOneWidget);
      expect(find.text('Send for approval'), findsOneWidget);
    });

    testWidgets('an earlier try that was saved is explained', (tester) async {
      server.routes['POST /api/requisitions'] = (_) =>
          failure(422, 'IDEMPOTENCY_KEY_REUSED');
      await fillNew(tester);
      await tester.open('Save draft');
      expect(
        find.textContaining('earlier try was already saved'),
        findsOneWidget,
      );
    });

    testWidgets('a wrong line is marked, in the list and in its form', (
      tester,
    ) async {
      server.routes['POST /api/requisitions'] = (_) => failure(
        422,
        'VALIDATION_ERROR',
        fields: {
          'items.0.quantity': ['Too much.'],
        },
      );
      await fillNew(tester);
      await tester.open('Save draft');
      expect(find.text('Line 1, quantity: Too much.'), findsOneWidget);
      expect(find.text('Quantity: Too much.'), findsOneWidget);
      await tester.open('Change');
      expect(find.text('Too much.'), findsOneWidget);
    });

    testWidgets('editing keeps line IDs, and a newer version is loaded', (
      tester,
    ) async {
      server.routes['PUT /api/requisitions/d1'] = (request) =>
          (request.data as Map)['row_version'] == 5
          ? failure(409, 'CONFLICT', message: 'Changed by someone else.')
          : ok(draft());
      await openDraft(tester);
      await tester.open('Edit');
      server.routes['GET /api/requisitions/d1'] = (_) =>
          ok(draft(rowVersion: 6));
      await tester.open('Save');
      expect(find.text('Changed by someone else.'), findsOneWidget);
      final sent = server.last('PUT /api/requisitions/d1').data as Map;
      expect(((sent['items'] as List).single as Map)['id'], 'i1');
      await tester.open('Reload');
      await tester.open('Save');
      final again = server.last('PUT /api/requisitions/d1').data as Map;
      expect(again['row_version'], 6);
      expect(find.text('Requisition saved.'), findsOneWidget);
    });

    testWidgets('leaving asks only when something changed', (tester) async {
      await openDraft(tester);
      await tester.open('Edit');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Send for approval'), findsOneWidget);
      await tester.open('Edit');
      await tester.enterText(find.byType(TextFormField).first, 'New purpose');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
      await tester.open('Leave');
      expect(find.text('Send for approval'), findsOneWidget);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('large text fits on a small ${brightness.name} screen', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      server.routes['GET /api/requisitions/d1'] = (_) => ok(draft());
      server.routes['GET /api/approvals/delegations'] = (_) => page([]);

      // An overflow anywhere fails the test.
      await tester.pumpSignedIn(server);
      await tester.tap(find.byIcon(Icons.task_alt).last);
      await tester.pumpAndSettle();
      await tester.open('REQUISITION/d1');
      await tester.open('Approve');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      for (final tab in ['Files', 'Approval', 'History', 'Revisions']) {
        await tester.open(tab);
      }
      await tester.open('Details');
      await tester.open('Edit');
      await tester.open('Change');
      expect(find.text('Change item'), findsOneWidget);
    });
  }
}
