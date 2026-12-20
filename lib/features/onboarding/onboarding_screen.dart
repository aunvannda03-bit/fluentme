import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';

const bandChoices = [5.5, 6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0];
const levelChoices = ['B1', 'B1–B2', 'B2', 'C1'];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController();
  String _level = 'B1–B2';
  double _band = 7.5;
  double _enMin = 30, _zhMin = 30;
  String _display = 'full';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_enMin + _zhMin < 10) {
      showMessage(context, 'Please plan at least 10 minutes a day.');
      return;
    }
    ref.read(appProvider.notifier).updateProfile((p) {
      p.name = _name.text.trim();
      p.enLevel = _level;
      p.ieltsTarget = _band;
      p.enMinutes = _enMin.round();
      p.zhMinutes = _zhMin.round();
      p.zhDisplay = _display;
    });
    context.go('/choose');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Wordmark(size: 24)),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
          const Text("Let's set up your learning", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('You can change any of this later in Profile.', style: TextStyle(color: mutedText(context))),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Your name'),
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                FlagBadge(FlagKind.uk, size: 34),
                SizedBox(width: 10),
                Text('English Academy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.english)),
              ]),
              const SizedBox(height: 4),
              Text('British English · IELTS Academic', style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 14),
              const Text('Your English level', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: [for (final l in levelChoices) ButtonSegment(value: l, label: Text(l))],
                selected: {_level},
                onSelectionChanged: (s) => setState(() => _level = s.first),
              ),
              const SizedBox(height: 14),
              const Text('Target IELTS overall band', style: TextStyle(fontWeight: FontWeight.w600)),
              Wrap(spacing: 8, children: [
                for (final b in bandChoices)
                  ChoiceChip(label: Text(b.toStringAsFixed(1)), selected: _band == b, onSelected: (_) => setState(() => _band = b)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                FlagBadge(FlagKind.china, size: 34),
                SizedBox(width: 10),
                Text('Chinese Academy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.chinese)),
              ]),
              const SizedBox(height: 4),
              Text('Mandarin from complete beginner · Simplified characters · HSK 3.0',
                  style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 14),
              const Text('Show Chinese as', style: TextStyle(fontWeight: FontWeight.w600)),
              RadioGroup<String>(
                groupValue: _display,
                onChanged: (v) => setState(() => _display = v ?? 'full'),
                child: const Column(children: [
                  RadioListTile(value: 'full', title: Text('Characters + pinyin + English'), contentPadding: EdgeInsets.zero),
                  RadioListTile(value: 'py', title: Text('Characters + pinyin'), contentPadding: EdgeInsets.zero),
                  RadioListTile(value: 'hz', title: Text('Characters only'), contentPadding: EdgeInsets.zero),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Daily target', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text('${(_enMin + _zhMin).round()} minutes a day', style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 8),
              Text('English: ${_enMin.round()} min'),
              Slider(value: _enMin, min: 0, max: 90, divisions: 18, activeColor: AppColors.english, onChanged: (v) => setState(() => _enMin = v)),
              Text('Chinese: ${_zhMin.round()} min'),
              Slider(value: _zhMin, min: 0, max: 90, divisions: 18, activeColor: AppColors.chinese, onChanged: (v) => setState(() => _zhMin = v)),
            ]),
          ),
          const SizedBox(height: 16),
          Text(
            'FluentMe practice questions are original. AI scores are estimates, not official IELTS or HSK results. '
            'FluentMe is not affiliated with IELTS or HSK.',
            style: TextStyle(fontSize: 13, color: mutedText(context)),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Continue')),
        ]),
      );
}
