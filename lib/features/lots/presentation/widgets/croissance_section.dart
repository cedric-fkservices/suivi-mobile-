import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/croissance_models.dart';

final croissanceProvider = FutureProvider.autoDispose
    .family<Croissance, String>((ref, lotId) async {
      final json =
          await ref.watch(apiClientProvider).get('/lots/$lotId/croissance')
              as Map<String, dynamic>;
      return Croissance.fromJson(json);
    });

const _vert = Color(0xFF16A34A);
const _rouge = Color(0xFFDC2626);
const _orange = Color(0xFFF97316);
const _gris = Color(0xFF9CA3AF);

String _jour(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

class CroissanceSection extends ConsumerStatefulWidget {
  const CroissanceSection({required this.lotId, super.key});

  final String lotId;

  @override
  ConsumerState<CroissanceSection> createState() => _CroissanceSectionState();
}

class _CroissanceSectionState extends ConsumerState<CroissanceSection> {
  int _onglet = 0;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(croissanceProvider(widget.lotId));

    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Impossible de charger le suivi : $e',
          style: const TextStyle(color: AppColors.textDanger),
        ),
      ),
      data: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EnClair(resume: c.resume, alerte: c.stagnation),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (i, titre) in const [
                'Croissance',
                'Alimentation',
                'Mortalité',
              ].indexed)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(titre),
                    selected: _onglet == i,
                    onSelected: (_) => setState(() => _onglet = i),
                    selectedColor: AppColors.bgPrimarySubtle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_onglet == 0) _Croissance(c: c),
          if (_onglet == 1) _Alimentation(c: c),
          if (_onglet == 2) _Mortalite(c: c),
        ],
      ),
    );
  }
}

class _EnClair extends StatelessWidget {
  const _EnClair({required this.resume, required this.alerte});

  final List<String> resume;
  final bool alerte;

  @override
  Widget build(BuildContext context) {
    final couleur = alerte ? AppColors.textWarning : AppColors.bgPrimary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: couleur, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'En clair',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          for (final phrase in resume)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(phrase, style: AppTextStyles.bodyMd),
            ),
        ],
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({
    required this.titre,
    required this.aide,
    required this.child,
    this.legende = const [],
  });

  final String titre;
  final String aide;
  final Widget child;
  final List<(Color, String)> legende;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre, style: AppTextStyles.bodyMdMedium),
          const SizedBox(height: 2),
          Text(aide, style: AppTextStyles.bodySm),
          if (legende.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                for (final (couleur, texte) in legende)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, color: couleur),
                      const SizedBox(width: 4),
                      Text(texte, style: AppTextStyles.bodySm),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Vide extends StatelessWidget {
  const _Vide(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(child: Text(texte, style: AppTextStyles.bodySm)),
  );
}

class _Croissance extends StatelessWidget {
  const _Croissance({required this.c});

  final Croissance c;

  @override
  Widget build(BuildContext context) {
    final points = c.points;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Carte(
          titre: "Poids moyen d'un poisson",
          aide: 'Un point par pesée. Plus la courbe monte, mieux ils grandissent.',
          child: points.length < 2
              ? const _Vide('La courbe apparaît dès la deuxième pesée.')
              : SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _LignePainter(
                      valeurs: points.map((p) => p.poidsG).toList(),
                      dates: points.map((p) => p.date).toList(),
                      marqueurs: c.calibrages.map((m) => m.date).toList(),
                      couleur: c.stagnation ? AppColors.textWarning : _vert,
                    ),
                  ),
                ),
        ),
        if (c.calibrages.isNotEmpty)
          _Carte(
            titre: 'Calibrages',
            aide: 'Les traits verticaux du graphique marquent ces dates.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in c.calibrages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${_jour(m.date)} · ${m.libelle}',
                      style: AppTextStyles.bodySm,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Alimentation extends StatelessWidget {
  const _Alimentation({required this.c});

  final Croissance c;

  @override
  Widget build(BuildContext context) {
    final jours = c.alimentation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (c.conversion != null) _ConversionCarte(conversion: c.conversion!),
        _graphiqueAliment(jours),
      ],
    );
  }

  Widget _graphiqueAliment(List<CroissanceRepas> jours) {
    return _Carte(
      titre: 'Aliment donné chaque jour',
      aide: 'Les barres vertes montrent ce qui a été donné ; le trait gris, ce qui était conseillé.',
      legende: const [(_vert, 'Réellement donné'), (_gris, 'Conseillé')],
      child: jours.isEmpty
          ? const _Vide('Aucun repas enregistré ces 30 derniers jours.')
          : SizedBox(
              height: 200,
              width: double.infinity,
              child: CustomPaint(
                painter: _BarresPainter(
                  etiquettes: jours.map((j) => _jour(j.date)).toList(),
                  principales: jours.map((j) => j.reelG.toDouble()).toList(),
                  secondaires: const [],
                  ligne: jours.map((j) => j.conseilleG?.toDouble()).toList(),
                  couleur: _vert,
                  couleurSecondaire: _orange,
                ),
              ),
            ),
    );
  }
}

String _valeurFcr(double? v, [int d = 2]) =>
    v == null ? '—' : v.toStringAsFixed(d).replaceAll('.', ',');

/// Indice de conversion alimentaire, expliqué simplement : combien de kg d'aliment pour 1 kg de poisson.
class _ConversionCarte extends StatelessWidget {
  const _ConversionCarte({required this.conversion});

  final Conversion conversion;

  @override
  Widget build(BuildContext context) {
    final c = conversion;
    const ligne = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13,
      color: AppColors.textSecondary,
    );
    const gras = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );

    return _Carte(
      titre: "Indice de conversion de l'aliment (FCR)",
      aide:
          "Combien de kilos d'aliment faut-il donner pour fabriquer 1 kilo de poisson ? Plus le chiffre est petit, mieux vos poissons transforment l'aliment en chair.",
      legende: const [],
      child: !c.disponible
          ? _Vide(
              '${c.raison ?? "La conversion n'est pas encore calculable."}\n\nIl faut que le cycle ait été pesé au moins une fois et que les agents aient validé des nourrissages.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgPrimarySubtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Vous avez donné ${_valeurFcr(c.alimentKg, 1)} kg d\'aliment et vos poissons ont pris ${_valeurFcr(c.gainKg, 1)} kg : il faut environ ${_valeurFcr(c.fcrEconomique)} kg d\'aliment pour produire 1 kg de poisson.',
                    style: gras,
                  ),
                ),
                const SizedBox(height: 12),
                _Explique(
                  _valeurFcr(c.fcrEconomique),
                  'FCR économique',
                  "Le chiffre à retenir. Il compte seulement le poids des poissons vivants.",
                ),
                _Explique(
                  _valeurFcr(c.fcrBiologique),
                  'FCR biologique',
                  "Même calcul en comptant aussi le poids des poissons morts, qui ont mangé avant de mourir. Plus l'écart avec le FCR économique est grand, plus la mortalité vous a coûté d'aliment.",
                ),
                _Explique(
                  '${_valeurFcr(c.rendementPourcent, 1)} %',
                  "Rendement de l'aliment",
                  'Sur 100 kg d\'aliment donnés, ${_valeurFcr(c.rendementPourcent, 0)} kg se sont transformés en poisson. Plus il est haut, mieux c\'est.',
                ),
                if (c.coutParKgGainFcfa != null)
                  _Explique(
                    '${_valeurFcr(c.coutParKgGainFcfa, 0)} FCFA',
                    'Aliment dépensé par kg de poisson',
                    "Ce que l'aliment vous coûte pour fabriquer 1 kg de poisson. Comparez-le au prix auquel vous le vendez.",
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      "Le coût par kg de poisson n'est pas calculable : le prix d'un aliment n'est pas renseigné dans le stock.",
                      style: ligne,
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  "D'où viennent ces chiffres : ${_valeurFcr(c.alimentKg, 1)} kg d'aliment validés par les agents, un gain de ${_valeurFcr(c.gainKg, 1)} kg (poids total à la dernière pesée − poids de départ + poissons récoltés), et ${_valeurFcr(c.mortsKg, 1)} kg de poissons morts. Le calcul s'arrête à la dernière pesée : pesez régulièrement pour qu'il soit précis.",
                  style: ligne,
                ),
                if (c.aliments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Aliment par aliment', style: gras),
                  const SizedBox(height: 2),
                  const Text(
                    "Un FCR plus petit veut dire un aliment qui fait grossir davantage pour la même quantité. Le chiffre est exact quand l'aliment a été donné seul entre deux pesées, approché quand plusieurs se mélangent.",
                    style: ligne,
                  ),
                  for (final a in c.aliments)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(child: Text(a.nom, style: ligne)),
                          Text(
                            'FCR ${_valeurFcr(a.fcrEconomique)} · ${_valeurFcr(a.alimentKg, 1)} kg donnés',
                            style: gras,
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

/// Un chiffre du FCR suivi d'une phrase qui dit ce qu'il signifie.
class _Explique extends StatelessWidget {
  const _Explique(this.valeur, this.libelle, this.explication);

  final String valeur;
  final String libelle;
  final String explication;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              valeur,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  libelle,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  explication,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Mortalite extends StatelessWidget {
  const _Mortalite({required this.c});

  final Croissance c;

  @override
  Widget build(BuildContext context) {
    final jours = c.mortalites;
    final aCalibre = jours.any((j) => j.constates > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Carte(
          titre: 'Poissons morts par jour',
          aide: 'Un jour sans barre : aucun poisson mort déclaré.',
          legende: aCalibre
              ? const [(_rouge, 'Morts du jour'), (_orange, 'Constatés au calibrage')]
              : const [],
          child: jours.isEmpty
              ? const _Vide('Aucune mortalité enregistrée.')
              : SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _BarresPainter(
                      etiquettes: jours.map((j) => _jour(j.date)).toList(),
                      principales: jours.map((j) => j.morts.toDouble()).toList(),
                      secondaires: jours.map((j) => j.constates.toDouble()).toList(),
                      ligne: const [],
                      couleur: _rouge,
                      couleurSecondaire: _orange,
                    ),
                  ),
                ),
        ),
        _Carte(
          titre: 'Phases',
          aide: 'La phase change à chaque calibrage.',
          child: Column(
            children: [
              for (final p in c.phases)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${p.libelle} · ${p.cycle}${p.enCours ? ' (en cours)' : ''}',
                          style: AppTextStyles.bodySm,
                        ),
                      ),
                      Text(
                        '${p.morts + p.constates} morts sur ${p.effectifDebut} · ${p.tauxPourcent.toStringAsFixed(1)} %',
                        style: AppTextStyles.bodyMdMedium,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

void _texte(Canvas canvas, String t, Offset o, {bool droite = false, bool centre = false}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final x = droite ? o.dx - tp.width : (centre ? o.dx - tp.width / 2 : o.dx);
  tp.paint(canvas, Offset(x, o.dy - tp.height / 2));
}

String _nombre(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

const _gauche = 36.0;
const _bas = 18.0;

void _grille(Canvas canvas, Size size, double max) {
  final trait = Paint()
    ..color = AppColors.borderDefault
    ..strokeWidth = 1;
  for (var i = 0; i <= 4; i++) {
    final y = (size.height - _bas) * (1 - i / 4);
    canvas.drawLine(Offset(_gauche, y), Offset(size.width, y), trait);
    _texte(canvas, _nombre(max * i / 4), Offset(_gauche - 4, y), droite: true);
  }
}

class _LignePainter extends CustomPainter {
  _LignePainter({
    required this.valeurs,
    required this.dates,
    required this.marqueurs,
    required this.couleur,
  });

  final List<double> valeurs;
  final List<DateTime> dates;
  final List<DateTime> marqueurs;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final max = valeurs.reduce((a, b) => a > b ? a : b) * 1.1;
    _grille(canvas, size, max);

    final debut = dates.first.millisecondsSinceEpoch.toDouble();
    final etendue = (dates.last.millisecondsSinceEpoch - debut).clamp(1, double.infinity);
    final largeur = size.width - _gauche - 6;
    final hauteur = size.height - _bas;
    double x(DateTime d) => _gauche + (d.millisecondsSinceEpoch - debut) / etendue * largeur;
    double y(double v) => hauteur * (1 - v / max);

    final tirets = Paint()
      ..color = _gris
      ..strokeWidth = 1;
    for (final m in marqueurs) {
      final mx = x(m).clamp(_gauche, size.width);
      for (var py = 0.0; py < hauteur; py += 8) {
        canvas.drawLine(Offset(mx, py), Offset(mx, py + 4), tirets);
      }
    }

    final chemin = Path();
    for (var i = 0; i < valeurs.length; i++) {
      final p = Offset(x(dates[i]), y(valeurs[i]));
      i == 0 ? chemin.moveTo(p.dx, p.dy) : chemin.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      chemin,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final point = Paint()..color = couleur;
    for (var i = 0; i < valeurs.length; i++) {
      canvas.drawCircle(Offset(x(dates[i]), y(valeurs[i])), 3.5, point);
    }

    _texte(canvas, _jour(dates.first), Offset(_gauche, size.height - 6));
    _texte(canvas, _jour(dates.last), Offset(size.width, size.height - 6), droite: true);
    _texte(
      canvas,
      '${_nombre(valeurs.last)} g',
      Offset(x(dates.last), y(valeurs.last) - 12),
      droite: true,
    );
  }

  @override
  bool shouldRepaint(covariant _LignePainter old) => true;
}

class _BarresPainter extends CustomPainter {
  _BarresPainter({
    required this.etiquettes,
    required this.principales,
    required this.secondaires,
    required this.ligne,
    required this.couleur,
    required this.couleurSecondaire,
  });

  final List<String> etiquettes;
  final List<double> principales;
  final List<double> secondaires;
  final List<double?> ligne;
  final Color couleur;
  final Color couleurSecondaire;

  @override
  void paint(Canvas canvas, Size size) {
    var max = 1.0;
    for (var i = 0; i < principales.length; i++) {
      final total = principales[i] + (i < secondaires.length ? secondaires[i] : 0);
      if (total > max) max = total;
    }
    for (final l in ligne) {
      if (l != null && l > max) max = l;
    }
    max *= 1.1;
    _grille(canvas, size, max);

    final n = principales.length;
    final largeur = size.width - _gauche - 6;
    final hauteur = size.height - _bas;
    final pas = largeur / n;
    final barre = (pas * 0.7).clamp(2.0, 28.0);
    double y(double v) => hauteur * (1 - v / max);

    for (var i = 0; i < n; i++) {
      final cx = _gauche + pas * (i + 0.5);
      final haut = principales[i];
      if (haut > 0) {
        canvas.drawRect(
          Rect.fromLTRB(cx - barre / 2, y(haut), cx + barre / 2, hauteur),
          Paint()..color = couleur,
        );
      }
      final second = i < secondaires.length ? secondaires[i] : 0;
      if (second > 0) {
        canvas.drawRect(
          Rect.fromLTRB(cx - barre / 2, y(haut + second), cx + barre / 2, y(haut)),
          Paint()..color = couleurSecondaire,
        );
      }
    }

    if (ligne.any((l) => l != null)) {
      final trait = Paint()
        ..color = _gris
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final chemin = Path();
      var debute = false;
      for (var i = 0; i < n && i < ligne.length; i++) {
        final l = ligne[i];
        if (l == null) continue;
        final p = Offset(_gauche + pas * (i + 0.5), y(l));
        debute ? chemin.lineTo(p.dx, p.dy) : chemin.moveTo(p.dx, p.dy);
        debute = true;
      }
      canvas.drawPath(chemin, trait);
    }

    final saut = (n / 5).ceil().clamp(1, n);
    for (var i = 0; i < n; i += saut) {
      _texte(canvas, etiquettes[i], Offset(_gauche + pas * (i + 0.5), size.height - 6), centre: true);
    }
  }

  @override
  bool shouldRepaint(covariant _BarresPainter old) => true;
}
