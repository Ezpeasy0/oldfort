import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../chat/presentation/chat_widgets.dart';
import 'hearing_test_page.dart';
import 'memory_game_page.dart';

class MemoryAndHearingTestPage extends StatelessWidget {
  const MemoryAndHearingTestPage({
    super.key,
    this.onOpenMemoryGame,
    this.onOpenHearingTest,
    this.memoryImageAsset =
        'assets/images/memoryandhearingtest/memory_test.jpg',
    this.hearingImageAsset =
        'assets/images/memoryandhearingtest/hearing_test.jpg',
  });

  final VoidCallback? onOpenMemoryGame;
  final VoidCallback? onOpenHearingTest;
  final String memoryImageAsset;
  final String hearingImageAsset;

  void _handleMemoryTap(BuildContext context) {
    if (onOpenMemoryGame != null) {
      onOpenMemoryGame!();
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const MemoryGamePage()));
  }

  void _handleHearingTap(BuildContext context) {
    if (onOpenHearingTest != null) {
      onOpenHearingTest!();
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const HearingTestPage()));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: BackTextButton(),
            ),
            const SizedBox(height: 16),
            Text(
              'เกมทดสอบ\nสุขภาพ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 38,
                height: 1.25,
                fontWeight: FontWeight.bold,
                fontFamily: AppTheme.fontFamily,
                color: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 36),
            ImageCard(
              image: memoryImageAsset,
              label: 'เกมทดสอบความจำ',
              onTap: () => _handleMemoryTap(context),
            ),
            ImageCard(
              image: hearingImageAsset,
              label: 'เกมฝึกการฟัง',
              onTap: () => _handleHearingTap(context),
            ),
          ],
        ),
      ),
    );
  }
}
