import '../../../core/format/words.dart';
import '../../../core/widgets/common.dart';
import 'approval_cycle.dart';

/// How an action on a task looks and what it asks for.
class TaskLook {
  const TaskLook({
    required this.label,
    required this.title,
    required this.hint,
    required this.text,
    required this.submit,
    required this.done,
    this.primary = false,
    this.danger = false,
    this.asksPerson = false,
  });

  final String label;
  final String title;
  final String hint;

  /// The label of the text to write.
  final String text;
  final String submit;
  final String done;
  final bool primary;
  final bool danger;
  final bool asksPerson;
}

/// The actions this app can do. Others that the server offers, such as
/// replacing an approver, are for admins and stay on the web.
const taskLooks = {
  'approve': TaskLook(
    label: 'Approve',
    title: 'Approve',
    hint: 'You approve the version shown on this page.',
    text: 'Remarks',
    submit: 'Approve',
    done: 'Approved.',
    primary: true,
  ),
  'return': TaskLook(
    label: 'Return',
    title: 'Return for correction',
    hint: 'The writer can correct it and send it again.',
    text: 'What has to change?',
    submit: 'Return',
    done: 'Returned for correction.',
  ),
  'reject': TaskLook(
    label: 'Reject',
    title: 'Reject',
    hint:
        'This is final: it cannot be sent again. Use Return if it only needs '
        'a correction.',
    text: 'Reason',
    submit: 'Reject',
    done: 'Rejected.',
    danger: true,
  ),
  'clarification': TaskLook(
    label: 'Ask a question',
    title: 'Ask the requester a question',
    hint: 'The approval waits until the requester answers.',
    text: 'Question',
    submit: 'Send question',
    done: 'Question sent.',
  ),
  'clarification-reply': TaskLook(
    label: 'Answer',
    title: 'Answer the question',
    hint: 'The approver then decides.',
    text: 'Answer',
    submit: 'Send answer',
    done: 'Answer sent.',
    primary: true,
  ),
  'delegate': TaskLook(
    label: 'Pass to a colleague',
    title: 'Pass this approval to a colleague',
    hint: 'They decide on your behalf.',
    text: 'Reason',
    submit: 'Pass on',
    done: 'Passed to your colleague.',
    asksPerson: true,
  ),
};

const _tones = {
  'APPROVED': Tone.good,
  'COMPLETED': Tone.good,
  'CARRIED_FORWARD': Tone.good,
  'PENDING': Tone.waiting,
  'ACTIVE': Tone.waiting,
  'RETURNED': Tone.warning,
  'CONFIG_ERROR': Tone.bad,
  'REJECTED': Tone.bad,
};

Tag cycleTag(String status) => Tag(switch (status) {
  'PENDING' => 'In progress',
  'CONFIG_ERROR' => 'Blocked',
  _ => words(status),
}, tone: _tones[status] ?? Tone.plain);

Tag levelTag(String status) => Tag(switch (status) {
  'WAITING' => 'Not started',
  'ACTIVE' => 'In progress',
  'COMPLETED' => 'Approved',
  'CARRIED_FORWARD' => 'Kept from before',
  _ => words(status),
}, tone: _tones[status] ?? Tone.plain);

String taskStatusWords(String status) => switch (status) {
  'PENDING' => 'Waiting',
  'WAITING_REPLY' => 'Waiting for an answer',
  'DELEGATED' => 'Passed on',
  'REASSIGNED' => 'Replaced',
  'CLOSED' => 'Not needed any more',
  _ => words(status),
};

String levelTitle(ApprovalLevel level) => level.name == null
    ? 'Level ${level.number}'
    : 'Level ${level.number}: ${level.name}';

/// Who has to say yes. Only worth saying when several people can.
String completionWords(ApprovalLevel level) => switch (level.completion) {
  'ANY' => 'One approval is enough',
  'MIN_N' => 'At least ${level.minimum} approvals',
  _ => 'All must approve',
};
