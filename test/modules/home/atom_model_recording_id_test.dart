// test/modules/home/atom_model_recording_id_test.dart
//
// Regression: recordings use UUID STRING ids - a numeric cast on recording_id
// broke every atom-list parse when the field first shipped (the "no atoms
// available" regression on the phone). The model must accept the string id
// and treat a missing field as null.
import 'package:flutter_test/flutter_test.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';

void main() {
  test('parses a UUID string recording_id', () {
    final atom = AtomModel.fromJson({
      'id': 'cde386b8-fc17-41c8-bdc6-5671a4d1f0dc',
      'title': 'Live meeting',
      'source': 'meeting',
      'status': 'completed',
      'recording_id': '79dbf9ae-021d-43a0-9769-07d24f52b317',
    });

    expect(atom.recordingId, '79dbf9ae-021d-43a0-9769-07d24f52b317');
  });

  test('parses a missing recording_id as null', () {
    final atom = AtomModel.fromJson({
      'id': 'cde386b8-fc17-41c8-bdc6-5671a4d1f0dc',
      'title': 'Note',
      'source': 'note',
      'status': 'completed',
    });

    expect(atom.recordingId, isNull);
  });
}
