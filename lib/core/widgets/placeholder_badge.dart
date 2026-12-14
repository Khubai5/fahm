import 'package:material_ui/material_ui.dart';

import '../i18n/strings.dart';
import 't.dart';

/// Marks anything that is a placeholder, so it is never mistaken for a
/// finished feature.
class PlaceholderBadge extends StatelessWidget {
  const PlaceholderBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.amber.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.amber.shade700),
        ),
        child: T(S.placeholder,
            style: TextStyle(fontSize: 11, color: Colors.amber.shade900)),
      );
}
