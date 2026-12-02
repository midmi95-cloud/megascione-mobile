import 'package:flutter/widgets.dart';
import '../../megascione/megascione_control.dart';

import '../../../shared/widgets/platform_ui/platform_ui.dart';

import '../../../shared/theme/theme_extensions.dart';
import '../../../shared/widgets/adaptive_route_shell.dart';

class SplashLauncherPage extends StatefulWidget {
  const SplashLauncherPage({super.key});

  @override
  State<SplashLauncherPage> createState() => _SplashLauncherPageState();
}

class _SplashLauncherPageState extends State<SplashLauncherPage> {
  bool _didPrecacheMarks = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecacheMarks) return;
    _didPrecacheMarks = true;
    precacheImage(const AssetImage('assets/icons/open_webui.png'), context);
    precacheImage(const AssetImage('assets/icons/hermes_agent.png'), context);
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveRouteShell(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MegascioneWelcome(),
            SizedBox.square(
              dimension: 24,
              child: AdaptiveProgressIndicator(
                strokeWidth: 2.5,
                color: context.conduitTheme.loadingIndicator,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
