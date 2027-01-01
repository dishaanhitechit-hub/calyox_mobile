import 'package:clayox_mobile/core/authentication/auth_controller.dart';
import 'package:clayox_mobile/core/authentication/auth_state.dart';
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

  Future<void> openTask(WidgetTester tester) async {
    await tester.pumpSignedIn(server);
    await tester.open('Approvals');
    await tester.open('REQUISITION/d1');
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextFormField), text);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  testWidgets('the number of waiting tasks is on the menu and dashboard', (
    tester,
  ) async {
    server.routes['GET /api/approvals/inbox'] = (_) => page([task()], total: 3);
    await tester.pumpSignedIn(server);
    expect(find.text('3'), findsNWidgets(2));
    expect(find.text('3 documents are waiting for you'), findsOneWidget);
  });

  testWidgets('approving names the revision that was read', (tester) async {
    server.routes['GET /api/requisitions/d1'] = (_) =>
        ok(requisition(doc: document(revision: 4, actions: [])));
    server.routes['POST /api/approvals/tasks/t1/approve'] = (_) {
      server.routes['GET /api/approvals/tasks'] = (_) => page([]);
      return ok(task(status: 'APPROVED', actions: []));
    };
    await openTask(tester);
    expect(find.text('Cement'), findsOneWidget);
    await tester.open('Approve');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(server.last('POST /api/approvals/tasks/t1/approve').data, {
      'revision_no': 4,
      'remarks': null,
    });
    expect(find.text('Approved.'), findsOneWidget);
    expect(find.text('This needs your approval'), findsNothing);
  });

  testWidgets('a changed document is loaded again before deciding', (
    tester,
  ) async {
    var current = 1;
    server.routes['GET /api/requisitions/d1'] = (_) => ok(
      requisition(
        quantity: '${90 - current * 10}.000',
        doc: document(revision: current, actions: []),
      ),
    );
    server.routes['POST /api/approvals/tasks/t1/approve'] = (request) =>
        (request.data as Map)['revision_no'] == current
        ? ok(task())
        : failure(
            409,
            'REVISION_CHANGED',
            message: 'The document has changed.',
          );
    await openTask(tester);
    current = 2;
    await tester.open('Approve');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('The document has changed.'), findsOneWidget);
    // Nothing can be sent again before reading the new version.
    expect(find.byType(FilledButton), findsNothing);
    await tester.open('Reload');
    expect(find.textContaining('70 BAG'), findsOneWidget);
    await tester.open('Approve');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(
      (server.last('POST /api/approvals/tasks/t1/approve').data
          as Map)['revision_no'],
      2,
    );
  });

  testWidgets('shows exactly the actions of the server that it knows', (
    tester,
  ) async {
    server.routes['GET /api/approvals/tasks'] = (_) => page([
      task(actions: ['reject', 'reassign', 'something-new']),
    ]);
    await openTask(tester);
    expect(find.text('Reject'), findsOneWidget);
    for (final other in ['Approve', 'Return', 'Pass to a colleague']) {
      expect(find.text(other), findsNothing);
    }
  });

  testWidgets('returning needs a reason', (tester) async {
    server.routes['POST /api/approvals/tasks/t1/return'] = (_) => ok(task());
    await openTask(tester);
    await tester.open('Return');
    await write(tester, '  ');
    expect(find.text('Please fill this in.'), findsOneWidget);
    expect(server.count('POST /api/approvals/tasks/t1/return'), 0);
    await write(tester, 'Reduce to 90');
    expect(server.last('POST /api/approvals/tasks/t1/return').data, {
      'revision_no': 1,
      'remarks': 'Reduce to 90',
    });
  });

  testWidgets('a decision without a connection can be sent again', (
    tester,
  ) async {
    server.routes['POST /api/approvals/tasks/t1/approve'] = offline;
    await openTask(tester);
    await tester.open('Approve');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);
    server.routes['POST /api/approvals/tasks/t1/approve'] = (_) => ok(task());
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Approved.'), findsOneWidget);
  });

  testWidgets('a task is passed on to one of the candidates', (tester) async {
    server.routes['GET /api/approvals/tasks/t1/candidates'] = (_) => ok([
      {
        'id': 'u7',
        'full_name': 'Hana Head',
        'job_title': 'Head',
        'department_name': 'Civil',
      },
    ]);
    server.routes['POST /api/approvals/tasks/t1/delegate'] = (_) => ok(task());
    await openTask(tester);
    await tester.open('Pass to a colleague');
    await tester.open('Colleague');
    expect(find.text('Head · Civil'), findsOneWidget);
    await tester.open('Hana Head');
    await write(tester, 'On leave');
    expect(server.last('POST /api/approvals/tasks/t1/delegate').data, {
      'revision_no': 1,
      'remarks': 'On leave',
      'user_id': 'u7',
    });
  });

  testWidgets('the requester answers a question', (tester) async {
    final question = task(
      status: 'WAITING_REPLY',
      question: 'Why so many?',
      actions: ['clarification-reply'],
    );
    server.routes['GET /api/approvals/inbox'] = (_) => page([question]);
    server.routes['GET /api/approvals/tasks'] = (_) => page([question]);
    server.routes['POST /api/approvals/tasks/t1/clarification-reply'] = (_) =>
        ok(task());
    await openTask(tester);
    expect(find.text('Question: Why so many?'), findsOneWidget);
    await tester.open('Answer');
    await write(tester, 'Two floors');
    // This route refuses a revision number.
    expect(
      server.last('POST /api/approvals/tasks/t1/clarification-reply').data,
      {'remarks': 'Two floors'},
    );
  });

  testWidgets('a task of another company opens without switching to it', (
    tester,
  ) async {
    server.routes['GET /api/auth/me'] = (_) =>
        ok(me(companies: [company('a'), company('b')]));
    server.routes['GET /api/approvals/inbox'] = (_) =>
        page([task(companyId: 'b')]);
    server.routes['GET /api/approvals/tasks'] = (_) =>
        page([task(companyId: 'b')]);
    server.routes['POST /api/approvals/tasks/t1/approve'] = (_) => ok(task());
    final store = MemoryStore(token: server.savedRefreshToken())
      ..company = {'user_id': 'u1', 'id': 'a', 'code': 'A', 'name': 'A'};
    final scope = await tester.pumpApp(server, store);
    await tester.open('Approvals');
    expect(find.textContaining('Company b'), findsOneWidget);
    await tester.open('REQUISITION/d1');
    for (final tab in ['Files', 'Approval', 'History', 'Revisions']) {
      await tester.open(tab);
    }
    await tester.open('Details');
    await tester.open('Approve');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    for (final route in [
      'GET /api/requisitions/d1',
      'GET /api/documents/d1/attachments',
      'GET /api/approvals/history',
      'GET /api/documents/d1/history',
      'GET /api/documents/d1/revisions',
      'POST /api/approvals/tasks/t1/approve',
    ]) {
      expect(server.last(route).headers['X-Company-Id'], 'b', reason: route);
    }
    final auth = scope.read(authControllerProvider) as SignedIn;
    expect(auth.company!.id, 'a');
  });

  testWidgets('arranging cover while away', (tester) async {
    server.routes['GET /api/approvals/delegations'] = (_) => page([]);
    server.routes['GET /api/approvals/colleagues'] = (_) => page([
      {
        'id': 'u7',
        'full_name': 'Hana Head',
        'job_title': null,
        'department_name': null,
      },
    ]);
    server.routes['POST /api/approvals/delegations'] = (_) => failure(
      409,
      'DELEGATION_OVERLAP',
      message: 'You already have a delegation for these dates.',
    );
    await tester.pumpSignedIn(server);
    await tester.open('Approvals');
    await tester.tap(find.byTooltip('Cover while away'));
    await tester.pumpAndSettle();
    expect(find.text('No cover arranged'), findsOneWidget);
    await tester.open('Arrange cover');
    await tester.open('Colleague');
    await tester.open('Hana Head');
    await tester.open('Last day');
    await tester.open('OK');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    final sent = server.last('POST /api/approvals/delegations').data as Map;
    expect(sent['delegate_user_id'], 'u7');
    expect(sent['ends_on'], matches(r'^\d{4}-\d\d-\d\d$'));
    expect(sent['doc_type'], isNull);
    expect(find.textContaining('already have a delegation'), findsOneWidget);
    server.routes['POST /api/approvals/delegations'] = (_) => ok({'id': 'x'});
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Cover arranged.'), findsOneWidget);
  });
}
