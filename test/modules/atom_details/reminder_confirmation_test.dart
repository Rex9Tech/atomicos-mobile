import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/atom_details/controllers/atom_details.controller.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/services/category.service.dart';
import 'package:atomicos_mobile/services/media.service.dart';

import '../../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHomeService home;

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en');
    home = FakeHomeService();
    Get.put<HomeService>(home);
    Get.put<MediaService>(FakeMediaService());
    Get.put<CategoryService>(FakeCategoryService());
  });

  tearDown(Get.reset);

  test('AtomModel separates proposed, confirmed/legacy, and dismissed reminders', () {
    final model = AtomModel.fromJson(const {
      'id': 'atom-1',
      'title': 'Weekly Sync',
      'metadata': {
        'reminders': [
          {'id': 'rem_1', 'title': 'Draft agenda', 'status': 'proposed'},
          {'id': 'rem_2', 'title': 'Confirmed task', 'status': 'confirmed'},
          {'id': 'rem_3', 'title': 'Dismissed item', 'status': 'dismissed'},
          {'id': 'rem_4', 'title': 'Legacy task'},
        ],
      },
    });

    expect(
      model.proposedReminders.map((r) => r['id']),
      ['rem_1'],
    );
    expect(
      model.confirmedReminders.map((r) => r['id']),
      ['rem_2', 'rem_4'],
    );
  });

  test('AtomDetailsController pre-checks proposed reminders and sends confirm/dismiss lists', () async {
    final controller = AtomDetailsController();
    controller.atomId.value = 'atom-1';
    controller.atom.value = AtomModel.fromJson(const {
      'id': 'atom-1',
      'title': 'Sync',
      'metadata': {
        'reminders': [
          {'id': 'rem_1', 'title': 'Keep me', 'kind': 'task', 'status': 'proposed'},
          {'id': 'rem_2', 'title': 'Skip me', 'kind': 'task', 'status': 'proposed'},
        ],
      },
    });
    controller.onInit();

    expect(controller.selectedProposedIds, {'rem_1', 'rem_2'});

    controller.toggleProposedSelection('rem_2');
    expect(controller.selectedProposedIds, {'rem_1'});

    await controller.confirmSelectedReminders();

    expect(home.recordedReminderConfirms.length, 1);
    expect(home.recordedReminderConfirms.first['confirm_ids'], ['rem_1']);
    expect(home.recordedReminderConfirms.first['dismiss_ids'], ['rem_2']);

    controller.onClose();
  });

  test('AtomDetailsController editReminder sends trimmed title, UTC ISO due_at, and confirmed status', () async {
    final controller = AtomDetailsController();
    controller.atomId.value = 'atom-2';
    controller.atom.value = AtomModel.fromJson(const {
      'id': 'atom-2',
      'title': 'Sync',
    });

    final ok = await controller.editReminder(
      reminderId: 'rem_1',
      title: '  Send updated quote  ',
      dueAtLocal: DateTime.utc(2026, 12, 9, 10, 0),
    );

    expect(ok, isTrue);
    expect(home.recordedReminderUpdates.length, 1);
    expect(home.recordedReminderUpdates.first['title'], 'Send updated quote');
    expect(
      home.recordedReminderUpdates.first['status'],
      AtomReminderStatuses.confirmed,
    );
    expect(
      home.recordedReminderUpdates.first['due_at'],
      '2026-12-09T10:00:00.000Z',
    );
  });

  test('AtomModel filters Adjective+Animal placeholders and parses contact voice/linked flags', () {
    expect(AtomModel.isPlaceholderSpeaker('Blazing Fox'), isTrue);
    expect(AtomModel.isPlaceholderSpeaker('Swift Falcon 2'), isTrue);
    expect(AtomModel.isPlaceholderSpeaker('Speaker 1'), isTrue);
    expect(AtomModel.isPlaceholderSpeaker('Kyaw Kyaw'), isFalse);

    final model = AtomModel.fromJson(const {
      'id': 'atom-3',
      'title': 'Planning',
      'contacts': [
        {
          'id': 'ac-1',
          'contact_id': 'c-1',
          'display_name': 'Htet Aung',
          'email': 'htet@example.com',
          'linked': true,
          'has_voice_profile': true,
        },
      ],
      'transcript_segments': [
        {'speaker': 'Blazing Fox', 'text': 'Hi'},
        {'speaker': 'Su Su', 'text': 'Hello'},
      ],
    });

    expect(model.contacts.first.isLinked, isTrue);
    expect(model.contacts.first.hasVoiceProfile, isTrue);
    expect(model.peopleNames, ['Htet Aung']);
  });

  test('AtomDetailsController.renameSpeaker calls assignSpeaker with owner/email flags', () async {
    final controller = AtomDetailsController();
    controller.atomId.value = 'atom-4';
    controller.atom.value = AtomModel.fromJson(const {
      'id': 'atom-4',
      'title': 'Call',
      'transcript_segments': [
        {'speaker': 'Blazing Fox', 'text': 'Let us start.'},
      ],
    });

    final ok = await controller.renameSpeaker(
      oldSpeaker: 'Blazing Fox',
      newSpeaker: 'Harris',
      isOwner: true,
    );
    expect(ok, isTrue);
    expect(home.speakerAssignCalls.length, 1);
    expect(home.speakerAssignCalls.first[AtomKeys.isOwner], isTrue);
    expect(home.speakerAssignCalls.first[AtomKeys.newSpeaker], 'Harris');

    final okContact = await controller.renameSpeaker(
      oldSpeaker: 'Burning Tiger',
      newSpeaker: 'Min Min',
      isOwner: false,
      email: 'min@example.com',
    );
    expect(okContact, isTrue);
    expect(home.speakerAssignCalls.last[AtomKeys.isOwner], isFalse);
    expect(home.speakerAssignCalls.last[AtomKeys.email], 'min@example.com');
  });
}
