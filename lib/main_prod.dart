import 'app/bootstrap.dart';
import 'app/config/environment.dart';

void main() {
  bootstrap(const Environment(flavor: BuildFlavor.prod));
}
