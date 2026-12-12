// test/helpers/slash_command_input_helper_test.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/helpers/slash_command_input.helper.dart';

void main() {
  group('SlashCommandInputHelper', () {
    late TextEditingController controller;
    late RxString draft;
    late RxList<String> selected;
    late SlashCommandInputHelper helper;

    setUp(() {
      controller = TextEditingController();
      draft = ''.obs;
      selected = <String>[].obs;
      helper = SlashCommandInputHelper(
        textController: controller,
        draft: draft,
        selectedCommands: selected,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('toggling a command strips any /query filter and arms sentinel', () {
      helper.handleTextChanged('/ex');
      helper.toggleCommand('/exec-brief', stripLeadingSlashQuery: true);

      expect(selected, equals(['/exec-brief']));
      expect(draft.value, isEmpty);
      expect(controller.text, equals(SlashCommandInputHelper.sentinel));
    });

    test('typing text after selecting pill preserves pill and removes sentinel from draft', () {
      helper.toggleCommand('/exec-brief');
      helper.handleTextChanged('${SlashCommandInputHelper.sentinel}Summarize risks');

      expect(draft.value, equals('Summarize risks'));
      expect(controller.text, equals('Summarize risks'));
      expect(helper.buildOutgoingPrompt(), equals('/exec-brief Summarize risks'));
    });

    test('soft-keyboard backspace on empty field pops last slash pill atomically', () {
      helper.toggleCommand('/exec-brief');
      helper.toggleCommand('/decisions');
      expect(selected, equals(['/exec-brief', '/decisions']));

      // First empty-field backspace (sentinel removed) pops /decisions cleanly.
      final poppedFirst = helper.handleTextChanged('');
      expect(poppedFirst, isTrue);
      expect(selected, equals(['/exec-brief']));
      expect(controller.text, equals(SlashCommandInputHelper.sentinel));

      // Second empty-field backspace pops /exec-brief and leaves controller empty.
      final poppedSecond = helper.handleTextChanged('');
      expect(poppedSecond, isTrue);
      expect(selected, isEmpty);
      expect(controller.text, isEmpty);
    });

    test('backspacing typed text down to empty keeps pill intact until next backspace', () {
      helper.toggleCommand('/exec-brief');
      helper.handleTextChanged('${SlashCommandInputHelper.sentinel}hi');
      helper.handleTextChanged('h');

      // Deleting last visible character clears text without popping the pill yet.
      final poppedOnTextDelete = helper.handleTextChanged('');
      expect(poppedOnTextDelete, isFalse);
      expect(selected, equals(['/exec-brief']));
      expect(controller.text, equals(SlashCommandInputHelper.sentinel));

      // Next empty-field backspace pops the pill.
      final poppedNext = helper.handleTextChanged('');
      expect(poppedNext, isTrue);
      expect(selected, isEmpty);
    });

    test('hardware backspace on empty field pops last slash pill', () {
      helper.toggleCommand('/follow-up');
      final result = helper.handleKeyEvent(
        const KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.backspace,
          logicalKey: LogicalKeyboardKey.backspace,
          timeStamp: Duration.zero,
        ),
      );
      expect(result, equals(KeyEventResult.handled));
      expect(selected, isEmpty);
    });
  });
}
