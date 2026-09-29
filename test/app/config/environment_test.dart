import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/app/config/environment.dart';

void main() {
  group('Environment', () {
    test('isDev is true only for the dev flavor', () {
      const dev = Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: '');

      expect(dev.isDev, isTrue);
      expect(dev.isProd, isFalse);
    });

    test('isProd is true only for the prod flavor', () {
      const prod = Environment(flavor: BuildFlavor.prod, supabaseUrl: '', supabaseKey: '');

      expect(prod.isProd, isTrue);
      expect(prod.isDev, isFalse);
    });
  });
}
