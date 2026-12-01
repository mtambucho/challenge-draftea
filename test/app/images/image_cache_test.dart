import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/images/image_cache.dart';

void main() {
  group(ImageCacheLimits, () {
    test('keeps up to 2,000 files for 30 days (spec, F3)', () {
      expect(ImageCacheLimits.maxFiles, 2000);
      expect(ImageCacheLimits.maxAge, const Duration(days: 30));
    });
  });
}
