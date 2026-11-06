import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const requiredStar = TextSpan(
  text: ' *',
  style: TextStyle(color: AppColors.textDanger),
);

class RequiredLabel extends StatelessWidget {
  const RequiredLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text.rich(TextSpan(text: text, children: const [requiredStar]));
  }
}
