import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'room_code_boxes.dart';

String roomCodeDigits(String text) {
  final ascii = String.fromCharCodes(
    text.codeUnits.map((unit) {
      if (unit >= 0x660 && unit <= 0x669) return unit - 0x660 + 0x30;
      if (unit >= 0x6f0 && unit <= 0x6f9) return unit - 0x6f0 + 0x30;
      return unit;
    }),
  );
  return ascii.replaceAll(RegExp(r'[^0-9]'), '');
}

class RoomCodeInput extends StatelessWidget {
  const RoomCodeInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final reward = GameTokens.of(context).reward;
    return Semantics(
      label: context.l10n.roomCode,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: RoomCodeBoxes(
              code: controller.text,
              editable: true,
              nextColor: Theme.of(context).brightness == Brightness.dark
                  ? reward.gold
                  : reward.edge,
            ),
          ),
          Positioned.fill(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              decoration: const InputDecoration.collapsed(hintText: ''),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.go,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              showCursor: false,
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: Colors.transparent,
                fontSize: 30,
                letterSpacing: 14,
              ),
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  final digits = roomCodeDigits(newValue.text);
                  if (digits == newValue.text) return newValue;
                  return TextEditingValue(
                    text: digits,
                    selection: TextSelection.collapsed(offset: digits.length),
                  );
                }),
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: onChanged,
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
        ],
      ),
    );
  }
}
