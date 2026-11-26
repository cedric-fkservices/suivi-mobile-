import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_heure.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../stocks/domain/entities/stock_produit_entity.dart';
import '../../stocks/presentation/providers/stock_providers.dart';
import '../data/suivi_models.dart';
import 'suivi_providers.dart';

String _decimal(double valeur, {int chiffres = 1}) {
  final texte = valeur.toStringAsFixed(chiffres);
  final nettoye = texte.contains('.')
      ? texte.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : texte;
  return nettoye.replaceAll('.', ',');
}

String _message(Object erreur) =>
    erreur is ServerException ? erreur.message : 'Une erreur est survenue.';

class SuiviScreen extends ConsumerStatefulWidget {
  const SuiviScreen({super.key});

  @override
  ConsumerState<SuiviScreen> createState() => _SuiviScreenState();
}

class _SuiviScreenState extends ConsumerState<SuiviScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_synchroniser());
  }

  Future<void> _synchroniser() async {
    final restantes = await ref.read(suiviServiceProvider).envoyerEnAttente();
    if (mounted && restantes == 0) ref.invalidate(cyclesActifsProvider);
  }

  Future<void> _actualiser() async {
    await _synchroniser();
    ref.invalidate(cyclesActifsProvider);
    await ref
        .read(cyclesActifsProvider.future)
        .catchError((_) => <CycleActif>[]);
  }

  @override
  Widget build(BuildContext context) {
    final cycles = ref.watch(cyclesActifsProvider);
    final enAttente =
        ref.watch(saisiesEnAttenteProvider).value ?? const <SaisieEnAttente>[];
    final estPatron =
        ref.watch(authStateChangesProvider).value?.isPatron ?? false;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(RouteNames.agentHome),
                  ),
                  const Expanded(
                    child: Text(
                      'Suivi des cycles',
                      style: AppTextStyles.headingLg,
                    ),
                  ),
                ],
              ),
            ),
            if (enAttente.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bgWarningSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      color: AppColors.textWarning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${enAttente.length} saisie(s) en attente d\'envoi : '
                        '${enAttente.map((s) => '${s.lotCode} (${s.resume})').join(', ')}',
                        style: AppTextStyles.bodySm,
                      ),
                    ),
                    TextButton(
                      onPressed: _actualiser,
                      child: const Text('Envoyer'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _actualiser,
                child: cycles.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => ListView(
                    padding: const EdgeInsets.all(32),
                    children: [
                      const SizedBox(height: 60),
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 40,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Impossible de charger les cycles.\n${_message(e)}',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMd,
                      ),
                    ],
                  ),
                  data: (liste) => liste.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            Center(
                              child: Text(
                                'Aucun cycle en cours.',
                                style: AppTextStyles.bodyMd,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: liste.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) =>
                              _CycleCard(cycle: liste[i], estPatron: estPatron),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleCard extends ConsumerWidget {
  const _CycleCard({required this.cycle, required this.estPatron});

  final CycleActif cycle;
  final bool estPatron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jours = cycle.dernierePeseeLe == null
        ? null
        : DateTime.now().difference(cycle.dernierePeseeLe!).inDays;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cycle.code, style: AppTextStyles.headingMd),
          const SizedBox(height: 2),
          Text(
            '${cycle.emplacementNom} · ${cycle.espece}',
            style: AppTextStyles.bodySm,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Chiffre(
                  titre: 'Effectif',
                  valeur: '${cycle.effectifActuel}',
                ),
              ),
              if (cycle.temperatureRequise)
                Expanded(
                  child: _Chiffre(
                    titre: 'Eau',
                    valeur: cycle.temperatureC == null
                        ? 'à relever'
                        : '${_decimal(cycle.temperatureC!)} °C',
                    alerte: cycle.temperatureC == null,
                  ),
                ),
              Expanded(
                child: _Chiffre(
                  titre: 'Poids moyen',
                  valeur: '${_decimal(cycle.poidsMoyenG)} g',
                  note: jours == null
                      ? 'poids de départ'
                      : jours == 0
                      ? "pesé aujourd'hui"
                      : 'pesé il y a $jours j',
                  alerte: jours == null || jours > 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.heart_broken_outlined, size: 18),
                label: const Text('Morts'),
                onPressed: () => _ouvrir(context, _MortsSheet(cycle: cycle)),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.scale_outlined, size: 18),
                label: const Text('Pesée'),
                onPressed: () => _ouvrir(context, _PeseeSheet(cycle: cycle)),
              ),
              if (cycle.temperatureRequise)
                OutlinedButton.icon(
                  icon: const Icon(Icons.thermostat_outlined, size: 18),
                  label: const Text('Température'),
                  onPressed: () =>
                      _ouvrir(context, _TemperatureSheet(cycle: cycle)),
                ),
            ],
          ),
          if (estPatron) ...[
            const SizedBox(height: 14),
            _RationBloc(cycle: cycle),
          ],
        ],
      ),
    );
  }
}

Future<void> _ouvrir(BuildContext context, Widget feuille) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => feuille,
    );

class _Chiffre extends StatelessWidget {
  const _Chiffre({
    required this.titre,
    required this.valeur,
    this.note,
    this.alerte = false,
  });

  final String titre;
  final String valeur;
  final String? note;
  final bool alerte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titre, style: AppTextStyles.bodySm),
        Text(valeur, style: AppTextStyles.bodyMdMedium),
        if (note != null)
          Text(
            note!,
            style: AppTextStyles.bodySm.copyWith(
              color: alerte ? AppColors.textWarning : AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _RationBloc extends ConsumerWidget {
  const _RationBloc({required this.cycle});

  final CycleActif cycle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ration = ref.watch(
      rationConseilleeProvider((cycle.id, cycle.affectationId)),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgPrimarySubtle,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ration.when(
        loading: () => const Text('Calcul de la ration...'),
        error: (e, _) => Text(_message(e), style: AppTextStyles.bodySm),
        data: (r) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ration conseillée', style: AppTextStyles.bodySm),
            if (r.disponible) ...[
              Text(
                '${_decimal(r.rationJourG! / 1000, chiffres: 2)} kg par jour',
                style: AppTextStyles.headingMd,
              ),
              Text(
                'Matin ${r.rationMatinG} g · soir ${r.rationSoirG} g · '
                'taux ${_decimal(r.tauxPourcent!, chiffres: 2)} % · '
                'biomasse ${_decimal(r.biomasseKg)} kg',
                style: AppTextStyles.bodySm,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  r.rationActuelleG > 0
                      ? 'Appliquée : ${_decimal(r.rationActuelleG / 1000, chiffres: 2)} kg par jour'
                            '${r.fixeeParPatron ? ' (fixée par vous)' : ''}'
                            '${r.aMettreAJour && r.ecartPourcent != null ? ' · écart avec le conseil : ${r.ecartPourcent! > 0 ? '+' : ''}${r.ecartPourcent!.round()} %' : ''}'
                      : 'Aucune ration appliquée à ce bassin.',
                  style: AppTextStyles.bodySm.copyWith(
                    color: r.aMettreAJour
                        ? AppColors.textWarning
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              for (final avertissement in r.avertissements)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    avertissement,
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.textWarning,
                    ),
                  ),
                ),
              if (r.peseePerimee)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    r.joursDepuisPesee == null
                        ? 'Basée sur le poids de départ : faites une pesée.'
                        : 'Pesée de ${r.joursDepuisPesee} jours : la ration est sous-estimée.',
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.textWarning,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _ouvrir(
                    context,
                    _AppliquerSheet(cycle: cycle, ration: r),
                  ),
                  child: const Text('Appliquer au bassin'),
                ),
              ),
            ] else ...[
              Text(r.message ?? '', style: AppTextStyles.bodyMd),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _ouvrir(
                    context,
                    _AppliquerSheet(cycle: cycle, ration: r),
                  ),
                  child: const Text('Fixer ma ration'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeuilleBase extends StatelessWidget {
  const _FeuilleBase({required this.titre, required this.enfants});

  final String titre;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titre, style: AppTextStyles.headingMd),
            const SizedBox(height: 16),
            ...enfants,
          ],
        ),
      ),
    );
  }
}

class _MortsSheet extends ConsumerStatefulWidget {
  const _MortsSheet({required this.cycle});

  final CycleActif cycle;

  @override
  ConsumerState<_MortsSheet> createState() => _MortsSheetState();
}

class _MortsSheetState extends ConsumerState<_MortsSheet> {
  final _nombre = TextEditingController();
  final _motif = TextEditingController();
  DateTime _date = DateTime.now();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _nombre.dispose();
    _motif.dispose();
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final choix = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );
    if (choix != null) setState(() => _date = choix);
  }

  Future<void> _valider() async {
    final nombre = int.tryParse(_nombre.text.trim());
    if (nombre == null || nombre < 1) {
      setState(() => _erreur = 'Indiquez le nombre de poissons morts.');
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final resultat = await ref
          .read(suiviServiceProvider)
          .enregistrerMorts(
            cycle: widget.cycle,
            nombre: nombre,
            date: _date,
            motif: _motif.text,
          );
      ref.invalidate(cyclesActifsProvider);
      ref.invalidate(
        rationConseilleeProvider((widget.cycle.id, widget.cycle.affectationId)),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resultat == ResultatEnvoi.envoye
                ? '$nombre mort(s) enregistrée(s).'
                : 'Hors ligne : envoyé dès le retour du réseau.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = _message(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final jour =
        '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}';
    return _FeuilleBase(
      titre: 'Morts · ${widget.cycle.code}',
      enfants: [
        TextField(
          controller: _nombre,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Nombre de morts'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.event_outlined),
          label: Text('Date : $jour'),
          onPressed: _choisirDate,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _motif,
          decoration: const InputDecoration(labelText: 'Motif (facultatif)'),
        ),
        if (_erreur != null) ...[
          const SizedBox(height: 10),
          Text(
            _erreur!,
            style: AppTextStyles.bodySm.copyWith(color: AppColors.textDanger),
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _envoi ? null : _valider,
          child: Text(_envoi ? 'Envoi...' : 'Enregistrer'),
        ),
      ],
    );
  }
}

class _TemperatureSheet extends ConsumerStatefulWidget {
  const _TemperatureSheet({required this.cycle});

  final CycleActif cycle;

  @override
  ConsumerState<_TemperatureSheet> createState() => _TemperatureSheetState();
}

class _TemperatureSheetState extends ConsumerState<_TemperatureSheet> {
  final _temperature = TextEditingController();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _temperature.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final degres = double.tryParse(
      _temperature.text.trim().replaceAll(',', '.'),
    );
    if (degres == null) {
      setState(() => _erreur = "Indiquez la température de l'eau.");
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final resultat = await ref
          .read(suiviServiceProvider)
          .enregistrerTemperature(cycle: widget.cycle, temperatureC: degres);
      ref.invalidate(cyclesActifsProvider);
      ref.invalidate(
        rationConseilleeProvider((widget.cycle.id, widget.cycle.affectationId)),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resultat == ResultatEnvoi.envoye
                ? 'Température enregistrée.'
                : 'Hors ligne : envoyée dès le retour du réseau.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = _message(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FeuilleBase(
      titre: "Température de l'eau · ${widget.cycle.code}",
      enfants: [
        TextField(
          controller: _temperature,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: const InputDecoration(
            labelText: 'Température',
            suffixText: '°C',
          ),
        ),
        if (_erreur != null) ...[
          const SizedBox(height: 10),
          Text(
            _erreur!,
            style: AppTextStyles.bodySm.copyWith(color: AppColors.textDanger),
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _envoi ? null : _valider,
          child: Text(_envoi ? 'Envoi...' : 'Enregistrer'),
        ),
      ],
    );
  }
}

class _PeseeSheet extends ConsumerStatefulWidget {
  const _PeseeSheet({required this.cycle});

  final CycleActif cycle;

  @override
  ConsumerState<_PeseeSheet> createState() => _PeseeSheetState();
}

class _PeseeSheetState extends ConsumerState<_PeseeSheet> {
  final _poids = TextEditingController();
  final _nombre = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _poids.dispose();
    _nombre.dispose();
    _note.dispose();
    super.dispose();
  }

  double? get _poidsTotal =>
      double.tryParse(_poids.text.trim().replaceAll(',', '.'));

  int? get _nombrePesees => int.tryParse(_nombre.text.trim());

  double? get _moyenne {
    final p = _poidsTotal;
    final n = _nombrePesees;
    return p == null || n == null || n < 1 || p <= 0 ? null : p * 1000 / n;
  }

  Future<void> _valider() async {
    final poids = _poidsTotal;
    final nombre = _nombrePesees;
    if (poids == null || poids <= 0 || nombre == null || nombre < 1) {
      setState(
        () => _erreur = 'Indiquez le poids total et le nombre de poissons.',
      );
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final resultat = await ref
          .read(suiviServiceProvider)
          .enregistrerPesee(
            cycle: widget.cycle,
            poidsTotalKg: poids,
            nombrePesees: nombre,
            date: _date,
            note: _note.text,
          );
      ref.invalidate(cyclesActifsProvider);
      ref.invalidate(
        rationConseilleeProvider((widget.cycle.id, widget.cycle.affectationId)),
      );
      ref.invalidate(peseesProvider(widget.cycle.id));
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resultat == ResultatEnvoi.envoye
                ? 'Pesée enregistrée.'
                : 'Hors ligne : envoyée dès le retour du réseau.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = _message(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final moyenne = _moyenne;
    return _FeuilleBase(
      titre: "Pesée d'échantillon · ${widget.cycle.code}",
      enfants: [
        TextField(
          controller: _poids,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: "Poids total de l'échantillon",
            suffixText: 'kg',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nombre,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Nombre de poissons pesés',
          ),
        ),
        if (moyenne != null) ...[
          const SizedBox(height: 12),
          Text(
            'Poids moyen : ${_decimal(moyenne)} g',
            style: AppTextStyles.bodyMdMedium,
          ),
        ],
        const SizedBox(height: 12),
        ChampDateHeure(
          libelle: 'Pesé le',
          valeur: _date,
          onChanged: (d) => setState(() => _date = d),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          maxLength: 255,
          decoration: const InputDecoration(
            labelText: 'Note (facultatif)',
            hintText: 'Ex. : avant alimentation',
          ),
        ),
        if (_erreur != null) ...[
          const SizedBox(height: 10),
          Text(
            _erreur!,
            style: AppTextStyles.bodySm.copyWith(color: AppColors.textDanger),
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _envoi ? null : _valider,
          child: Text(_envoi ? 'Envoi...' : 'Enregistrer'),
        ),
        _HistoriquePesees(lotId: widget.cycle.id),
      ],
    );
  }
}

class _HistoriquePesees extends ConsumerWidget {
  const _HistoriquePesees({required this.lotId});

  final String lotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pesees = ref.watch(peseesProvider(lotId)).value;
    if (pesees == null || pesees.isEmpty) return const SizedBox.shrink();
    final recentes = pesees.take(8).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dernières pesées', style: AppTextStyles.bodyMdMedium),
          const SizedBox(height: 8),
          for (var i = 0; i < recentes.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${recentes[i].date.day.toString().padLeft(2, '0')}/${recentes[i].date.month.toString().padLeft(2, '0')}',
                      style: AppTextStyles.bodySm,
                    ),
                  ),
                  Text(
                    '${_decimal(recentes[i].poidsMoyenG)} g',
                    style: AppTextStyles.bodyMdMedium,
                  ),
                  SizedBox(
                    width: 72,
                    child: Text(
                      _variation(recentes, i),
                      textAlign: TextAlign.right,
                      style: AppTextStyles.bodySm,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _variation(List<PeseeHistorique> pesees, int i) {
    if (i + 1 >= pesees.length || pesees[i + 1].poidsMoyenG <= 0) return '';
    final ecart =
        (pesees[i].poidsMoyenG - pesees[i + 1].poidsMoyenG) /
        pesees[i + 1].poidsMoyenG *
        100;
    return '${ecart >= 0 ? '+' : ''}${_decimal(ecart)} %';
  }
}

class _AppliquerSheet extends ConsumerStatefulWidget {
  const _AppliquerSheet({required this.cycle, required this.ration});

  final CycleActif cycle;
  final RationConseillee ration;

  @override
  ConsumerState<_AppliquerSheet> createState() => _AppliquerSheetState();
}

class _AppliquerSheetState extends ConsumerState<_AppliquerSheet> {
  final _rationPatron = TextEditingController();
  String? _produitId;
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _rationPatron.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (_produitId == null) {
      setState(() => _erreur = 'Choisissez un aliment.');
      return;
    }
    final kg = double.tryParse(_rationPatron.text.trim().replaceAll(',', '.'));
    if (_rationPatron.text.trim().isNotEmpty && (kg == null || kg <= 0)) {
      setState(() => _erreur = 'Votre ration doit être un nombre de kg.');
      return;
    }
    if (kg == null && widget.ration.rationJourG == null) {
      setState(
        () => _erreur =
            'Aucune ration conseillée pour ce cycle : indiquez la vôtre.',
      );
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await ref
          .read(suiviServiceProvider)
          .appliquerRation(
            lotId: widget.cycle.id,
            affectationId: widget.cycle.affectationId,
            produitId: _produitId!,
            grammesJour: kg == null ? null : (kg * 1000).round(),
          );
      ref.invalidate(
        rationConseilleeProvider((widget.cycle.id, widget.cycle.affectationId)),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ration appliquée à ${widget.cycle.emplacementNom}.'),
          backgroundColor: AppColors.textSuccess,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = _message(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final aliments = (ref.watch(getStockProduitsStreamProvider).value ?? [])
        .where((p) => p.categorie == CategorieProduit.aliments)
        .toList();

    return _FeuilleBase(
      titre: 'Appliquer à ${widget.cycle.emplacementNom}',
      enfants: [
        DropdownButtonFormField<String>(
          initialValue: _produitId,
          decoration: const InputDecoration(labelText: 'Aliment'),
          items: [
            for (final a in aliments)
              DropdownMenuItem(value: a.id, child: Text(a.nom)),
          ],
          onChanged: (v) => setState(() => _produitId = v),
        ),
        const SizedBox(height: 12),
        Text(
          widget.ration.rationJourG == null
              ? 'Ration conseillée : non calculable pour ce cycle.'
              : 'Ration conseillée : ${_decimal(widget.ration.rationJourG! / 1000)} kg/jour',
          style: AppTextStyles.bodyMdMedium,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _rationPatron,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Votre ration (facultatif)',
            suffixText: 'kg/jour',
            hintText: widget.ration.rationJourG == null
                ? 'Obligatoire ici'
                : 'Vide : la conseillée',
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Vide : la ration conseillée, recalculée à chaque pesée. Remplie : votre chiffre, reçu par les agents et sorti du stock, gardé après les pesées.',
          style: AppTextStyles.bodySm,
        ),
        if (_erreur != null) ...[
          const SizedBox(height: 10),
          Text(
            _erreur!,
            style: AppTextStyles.bodySm.copyWith(color: AppColors.textDanger),
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _envoi ? null : _valider,
          child: Text(_envoi ? 'Envoi...' : 'Appliquer'),
        ),
      ],
    );
  }
}
