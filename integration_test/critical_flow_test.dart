import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/flow/critical_flow_test.dart' as critical_flow;
import '../test/flutter_test_config.dart';

/// The critical flow of `test/flow/critical_flow_test.dart` on a real
/// device or browser: the real engine, plugins and fonts, with the same
/// fake transport and connectivity.
///
/// `fvm flutter test integration_test -d <device>` on iOS and Android;
/// on Web, `flutter drive` with chromedriver (see the README).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // `flutter_test_config.dart` does not run here: compile the test SVG
  // that the fake images draw.
  setUpAll(() async {
    TestSvg.bytes = await const SvgStringLoader(TestSvg.source).loadBytes(null);
  });

  critical_flow.main();
}
