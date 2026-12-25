import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

class RoomCodeBoxes extends StatelessWidget {
  const RoomCodeBoxes({
    super.key,
    required this.code,
    required this.editable,
    this.nextColor,
  });

  final String code;
  final bool editable;
  final Color? nextColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = editable ? 44.0 : 42.0;
    final gap = editable ? 7.0 : 6.0;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 6 * width + 5 * gap),
        child: Row(
          textDirection: TextDirection.ltr,
          spacing: gap,
          children: List.generate(6, (index) {
            return Expanded(
              child: Container(
                height: editable ? 58 : 54,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(editable ? 14 : 13),
                  border: index == code.length && nextColor != null
                      ? Border.all(color: nextColor!, width: 2)
                      : null,
                ),
                alignment: Alignment.center,
                child: index < code.length
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          code[index],
                          style: Theme.of(context).textTheme.headlineSmall!
                              .copyWith(
                                color: colors.textPrimary,
                                fontSize: editable ? 30 : 29,
                                height: 1,
                              ),
                        ),
                      )
                    : null,
              ),
            );
          }),
        ),
      ),
    );
  }
}
