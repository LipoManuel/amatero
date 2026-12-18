// Supabase Edge Function: club-manage-member (Amatero)
//
// Ported from the Asteras Iteas club app. Members live in club_members and
// every action stays inside the caller's own club.
//
// Creates, edits, (de)activates, resets and deletes member accounts. Needs
// Supabase's admin API, so it runs on the server with the service-role key
// that Supabase injects automatically (SUPABASE_SERVICE_ROLE_KEY). That key
// never leaves Supabase: it is not in the app, the repo or any message.
//
// Every request must carry the caller's login token. The caller's profile
// decides what is allowed (see rules.ts):
//   admin  everything, any level.
//   coach  players only; no level/title/email changes, no hard delete.
// A spectator (read-only demo account, admin-only) can't use it at all.
//
// Request:  POST { action, ... }   (see the switch below)
// Response: 200 { ok: true, ... }  or  4xx/5xx { error, message }
import { createClient, type SupabaseClient } from 'npm:@supabase/supabase-js@2.45.4';

import {
  assertCanCreate,
  assertCanDelete,
  assertCanManage,
  assertCanSetActive,
  assertManager,
  type Caller,
  cleanMemberInput,
  generateTemporaryPassword,
  type Level,
  type MemberInput,
  needsOwnPassword,
  RuleError,
  type Target,
} from './rules.ts';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });

const randomInt = (max: number) => {
  const buf = new Uint32Array(1);
  crypto.getRandomValues(buf);
  return buf[0] % max;
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json(405, { error: 'method_not_allowed', message: 'POST only' });

  const admin = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  try {
    const caller = await loadCaller(admin, req);
    assertManager(caller);
    const body = await req.json().catch(() => ({}));

    switch (body.action) {
      case 'create':
        return json(200, await createMember(admin, caller, body));
      case 'update':
        return json(200, await updateMember(admin, caller, body.user_id, body.input ?? {}));
      case 'set_active':
        return json(200, await setActive(admin, caller, body.user_id, body.active === true));
      case 'reset_password':
        return json(200, await resetPassword(admin, caller, body.user_id));
      case 'delete':
        return json(200, await deleteMember(admin, caller, body.user_id));
      default:
        throw new RuleError(400, 'unknown_action', 'Άγνωστη ενέργεια.');
    }
  } catch (e) {
    if (e instanceof RuleError) return json(e.status, { error: e.code, message: e.message });
    console.error(e);
    return json(500, { error: 'server_error', message: 'Κάτι πήγε στραβά. Δοκίμασε ξανά.' });
  }
});

async function loadCaller(admin: SupabaseClient, req: Request): Promise<ClubCaller> {
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (!token) throw new RuleError(401, 'not_authenticated', 'Δεν είσαι συνδεδεμένος.');
  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) throw new RuleError(401, 'not_authenticated', 'Δεν είσαι συνδεδεμένος.');

  const { data: profile } = await admin
    .from('club_members')
    .select('id, level, active, club_id')
    .eq('id', data.user.id)
    .maybeSingle();
  if (!profile?.active) throw new RuleError(403, 'forbidden', 'Ο λογαριασμός σου δεν είναι ενεργός.');
  return { id: profile.id, level: profile.level as Level, clubId: profile.club_id as string };
}

type ClubCaller = Caller & { clubId: string };

async function loadTarget(admin: SupabaseClient, caller: ClubCaller, userId: unknown): Promise<Target> {
  if (typeof userId !== 'string' || !userId) {
    throw new RuleError(400, 'invalid_user', 'Λείπει το μέλος.');
  }
  const { data } = await admin
    .from('club_members')
    .select('id, level')
    .eq('id', userId)
    .eq('club_id', caller.clubId)
    .maybeSingle();
  if (!data) throw new RuleError(404, 'not_found', 'Το μέλος δεν βρέθηκε.');
  return { id: data.id, level: data.level as Level };
}

/** Two active members can't share a shirt number. */
async function assertShirtFree(
  admin: SupabaseClient,
  clubId: string,
  shirt: number | null | undefined,
  exceptId?: string,
) {
  if (shirt === null || shirt === undefined) return;
  let query = admin
    .from('club_members')
    .select('id, full_name')
    .eq('club_id', clubId)
    .eq('active', true)
    .eq('shirt_number', shirt);
  if (exceptId) query = query.neq('id', exceptId);
  const { data } = await query.limit(1);
  if (data && data.length > 0) {
    throw new RuleError(
      409,
      'duplicate_shirt_number',
      `Το νούμερο ${shirt} το φοράει ήδη ${data[0].full_name || 'άλλο μέλος'}.`,
    );
  }
}

function dbError(error: { code?: string; message?: string }): RuleError {
  if (error.code === '23505' && error.message?.includes('shirt_number')) {
    return new RuleError(409, 'duplicate_shirt_number', 'Ο αριθμός φανέλας χρησιμοποιείται ήδη.');
  }
  if (error.code === '23514' && error.message?.includes('position')) {
    return new RuleError(400, 'invalid_position', 'Μη έγκυρη θέση.');
  }
  console.error(error);
  return new RuleError(500, 'server_error', 'Κάτι πήγε στραβά. Δοκίμασε ξανά.');
}

// ---- Actions ----------------------------------------------------------------

async function createMember(
  admin: SupabaseClient,
  caller: ClubCaller,
  body: { input?: MemberInput; send_invite?: boolean; redirect_to?: string },
) {
  const input = cleanMemberInput(caller, body.input ?? {}, { creating: true });
  const level: Level = caller.level === 'coach' ? 'player' : input.level ?? 'player';
  assertCanCreate(caller, level);
  await assertShirtFree(admin, caller.clubId, input.shirt_number);

  const email = input.email!;
  // Invites can't carry app_metadata, so Amatero always uses a temporary
  // password. app_metadata (service role only) tells the new-user trigger
  // which club the account belongs to.
  const temporaryPassword = generateTemporaryPassword(randomInt);
  const { data: created, error: createError } = await admin.auth.admin.createUser({
    email,
    password: temporaryPassword,
    email_confirm: true,
    user_metadata: { full_name: input.full_name, phone: input.phone ?? null },
    app_metadata: { club_id: caller.clubId, club_level: level, must_change_password: needsOwnPassword(level) },
  });
  if (createError) throw authError(createError);
  const userId = created.user.id;

  // The new-user trigger created the profile; fill in the rest.
  const { email: _email, ...fields } = input;
  const { error } = await admin
    .from('club_members')
    .update({
      ...fields,
      level,
      title: caller.level === 'coach' ? 'Ποδοσφαιριστής' : fields.title ?? null,
      must_change_password: needsOwnPassword(level),
    })
    .eq('id', userId);
  if (error) {
    // Don't leave a half-created account behind.
    await admin.auth.admin.deleteUser(userId);
    throw dbError(error);
  }

  return { ok: true, member_id: userId, temporary_password: temporaryPassword };
}

function authError(error: { message?: string; code?: string; status?: number }): RuleError {
  const message = error.message ?? '';
  if (error.code === 'email_exists' || /already (been )?registered|already exists/i.test(message)) {
    return new RuleError(409, 'duplicate_email', 'Υπάρχει ήδη μέλος με αυτό το email.');
  }
  if (error.code === 'over_email_send_rate_limit' || /rate limit/i.test(message)) {
    return new RuleError(429, 'email_rate_limit', 'Στάλθηκαν πολλά email. Δοκίμασε αργότερα ή δημιούργησε το μέλος με προσωρινό κωδικό.');
  }
  console.error(error);
  return new RuleError(500, 'server_error', 'Κάτι πήγε στραβά. Δοκίμασε ξανά.');
}

async function updateMember(admin: SupabaseClient, caller: ClubCaller, userId: unknown, raw: MemberInput) {
  const target = await loadTarget(admin, caller, userId);
  assertCanManage(caller, target);
  const input = cleanMemberInput(caller, raw, { creating: false });
  if (input.level && input.level !== target.level && target.id === caller.id) {
    throw new RuleError(403, 'forbidden', 'Δεν μπορείς να αλλάξεις τον δικό σου ρόλο.');
  }
  if (input.shirt_number !== undefined) await assertShirtFree(admin, caller.clubId, input.shirt_number, target.id);

  if (input.email) {
    const { error } = await admin.auth.admin.updateUserById(target.id, {
      email: input.email,
      email_confirm: true,
    });
    if (error) throw authError(error);
  }
  if (Object.keys(input).length > 0) {
    // A spectator can't clear the flag themselves (they write nothing).
    const update = input.level && !needsOwnPassword(input.level)
      ? { ...input, must_change_password: false }
      : input;
    const { error } = await admin.from('club_members').update(update).eq('id', target.id);
    if (error) throw dbError(error);
    const sync: Record<string, unknown> = {};
    if (input.full_name !== undefined) sync.full_name = input.full_name;
    if (input.phone !== undefined) sync.phone = input.phone;
    if (input.email) sync.email = input.email;
    if (Object.keys(sync).length > 0) await admin.from('profiles').update(sync).eq('id', target.id);
  }
  return { ok: true, member_id: target.id };
}

async function setActive(admin: SupabaseClient, caller: ClubCaller, userId: unknown, active: boolean) {
  const target = await loadTarget(admin, caller, userId);
  assertCanSetActive(caller, target);
  // A deactivated member can't log in at all.
  const { error: banError } = await admin.auth.admin.updateUserById(target.id, {
    ban_duration: active ? 'none' : '876000h',
  });
  if (banError) throw authError(banError);
  const { error } = await admin.from('club_members').update({ active }).eq('id', target.id);
  if (error) throw dbError(error);
  return { ok: true, member_id: target.id, active };
}

async function resetPassword(admin: SupabaseClient, caller: ClubCaller, userId: unknown) {
  const target = await loadTarget(admin, caller, userId);
  assertCanManage(caller, target);
  const temporaryPassword = generateTemporaryPassword(randomInt);
  const { error } = await admin.auth.admin.updateUserById(target.id, { password: temporaryPassword });
  if (error) throw authError(error);
  await admin
    .from('club_members')
    .update({ must_change_password: needsOwnPassword(target.level) })
    .eq('id', target.id);
  return { ok: true, member_id: target.id, temporary_password: temporaryPassword };
}

/**
 * Hard delete (admin only). Removes the login and the profile. Their
 * attendance, squad places, goals/assists and cards are deleted with them
 * (personal data); matches, trainings and announcements they created stay,
 * with the author/creator cleared. To keep someone's history, deactivate
 * instead.
 */
async function deleteMember(admin: SupabaseClient, caller: ClubCaller, userId: unknown) {
  const target = await loadTarget(admin, caller, userId);
  assertCanDelete(caller, target);
  const { error } = await admin.auth.admin.deleteUser(target.id);
  if (error) throw authError(error);
  return { ok: true, member_id: target.id };
}
