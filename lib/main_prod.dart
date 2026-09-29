import 'app/bootstrap.dart';
import 'app/config/environment.dart';
import 'app/config/supabase_config.dart';

void main() {
  bootstrap(
    const Environment(
      flavor: BuildFlavor.prod,
      supabaseUrl: SupabaseConfig.supabaseUrl,
      supabaseKey: SupabaseConfig.supabaseKey,
    ),
  );
}
