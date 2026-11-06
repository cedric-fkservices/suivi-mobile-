import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class ProofPhoto extends StatelessWidget {
  const ProofPhoto({required this.url, this.height = 200, super.key});

  final String url;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            body: Center(
              child: InteractiveViewer(
                child: Image.network(url, errorBuilder: _erreur),
              ),
            ),
          ),
        ),
      ),
      child: Image.network(
        url,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : SizedBox(
                height: height,
                child: const Center(child: CircularProgressIndicator()),
              ),
        errorBuilder: _erreur,
      ),
    );
  }

  Widget _erreur(BuildContext context, Object error, StackTrace? stack) {
    return Container(
      height: height,
      width: double.infinity,
      color: AppColors.bgNeutralSubtle,
      alignment: Alignment.center,
      child: const Text(
        'Photo indisponible (lien expiré ou hors ligne).\nTirez pour rafraîchir.',
        textAlign: TextAlign.center,
        style: AppTextStyles.bodySm,
      ),
    );
  }
}
