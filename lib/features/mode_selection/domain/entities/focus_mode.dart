/// Which of FocusGuard's two operating modes the user is in.
///
/// Personal is the original, fully local-first experience — it never
/// touches the network. Community is the shared/room-based experience
/// introduced on top of it; entering it is the only thing that ever
/// initializes the Supabase client (see `SupabaseConfig`'s doc comment) —
/// choosing or staying in [personal] must never trigger any networking.
enum FocusMode { personal, community }
