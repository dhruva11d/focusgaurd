// Default entry point — used by `flutter run`/IDE debugging with no
// explicit `-t`/`--flavor`. Mirrors `main_dev.dart` exactly so the default
// experience is the dev flavor; `main_prod.dart` is the release entry
// point (see android/app/build.gradle.kts for the matching Gradle
// flavors).
import 'app/bootstrap.dart';
import 'app/config/environment.dart';
import 'app/config/supabase_config.dart';

void main() {
  bootstrap(
    const Environment(
      flavor: BuildFlavor.dev,
      supabaseUrl: SupabaseConfig.supabaseUrl,
      supabaseKey: SupabaseConfig.supabaseKey,
    ),
  );
}
