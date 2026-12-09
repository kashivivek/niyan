import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:myapp/providers/theme_provider.dart';

class TourStep {
  final IconData icon;
  final String title;
  final String body;
  const TourStep(this.icon, this.title, this.body);
}

/// The new-user walkthrough for standalone landlord mode.
const List<TourStep> appTourSteps = [
  TourStep(
    Icons.apartment_rounded,
    '1. Add your properties',
    'Open the Properties tab and tap + to add a building or house. '
        'Everything else (units, tenants, rent) lives inside a property.',
  ),
  TourStep(
    Icons.meeting_room_rounded,
    '2. Add units',
    'Open a property and add its units: flats, shops or rooms. '
        'Set the rent for each one. Switch to the Units view to see them all together.',
  ),
  TourStep(
    Icons.people_alt_rounded,
    '3. Assign tenants',
    'Open a unit and choose "Assign Tenant". Pick an existing tenant from the '
        'dropdown, or choose "+ Create New Tenant..." right there. Rent is then tracked for you.',
  ),
  TourStep(
    Icons.tune_rounded,
    '4. Make it yours',
    'In Settings > App Preferences you can change the currency, region, language '
        'and dark mode. You can replay this guide from there any time.',
  ),
];

/// Shows the walkthrough. Returns when the user finishes or skips it.
Future<void> showAppTour(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AppTourDialog(),
  );
}

class AppTourDialog extends StatefulWidget {
  const AppTourDialog({super.key});

  @override
  State<AppTourDialog> createState() => _AppTourDialogState();
}

class _AppTourDialogState extends State<AppTourDialog> {
  int _index = 0;

  bool get _isLast => _index == appTourSteps.length - 1;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? ThemeProvider.accentTeal : ThemeProvider.primaryNavy;
    final step = appTourSteps[_index];

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Quick guide',
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
                  const Spacer(),
                  TextButton(
                    key: const Key('tour_skip'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Skip'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: accent.withValues(alpha: 0.12),
                  child: Icon(step.icon, size: 32, color: accent),
                ),
              ),
              const SizedBox(height: 20),
              Text(step.title, style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(step.body, style: GoogleFonts.inter(fontSize: 14, height: 1.5)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < appTourSteps.length; i++)
                    Container(
                      width: i == _index ? 18 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == _index ? accent : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_index > 0)
                    TextButton(
                      key: const Key('tour_back'),
                      onPressed: () => setState(() => _index--),
                      child: const Text('Back'),
                    ),
                  const SizedBox(width: 4),
                  ElevatedButton(
                    key: const Key('tour_next'),
                    onPressed: () {
                      if (_isLast) {
                        Navigator.of(context).pop();
                      } else {
                        setState(() => _index++);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                    child: Text(_isLast ? 'Get started' : 'Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
