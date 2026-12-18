import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/crest.dart';

/// Shown for a moment after login while the app checks whether the member
/// has accepted the current team rules.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Crest(size: 88),
            SizedBox(height: 24),
            SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ],
        ),
      ),
    );
  }
}
