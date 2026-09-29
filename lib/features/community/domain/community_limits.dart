/// Field length limits shared between client-side validation and
/// `supabase/schema.sql`'s CHECK constraints (spec Phase 12) — kept in
/// one place so the two can't silently drift apart; a `TextField`'s
/// `maxLength` here is only the first line of defense (spec Phase 12's
/// whole point is that the DB constraint is the one that actually can't
/// be bypassed by a hand-crafted request).
abstract final class CommunityLimits {
  static const int maxRoomNameLength = 60;
  static const int maxDisplayNameLength = 40;
}
