// Permission and validation rules for the manage-member Edge Function.
// Pure functions (no Deno/Supabase imports) so they can be unit-tested:
//   node --experimental-strip-types --test supabase/functions/manage-member/rules.test.ts

export type Level = 'admin' | 'coach' | 'captain' | 'player' | 'staff' | 'spectator';

export const LEVELS: readonly Level[] = ['admin', 'coach', 'captain', 'player', 'staff', 'spectator'];

/**
 * A spectator (Θεατής) is a read-only demo account: it sees what the admin
 * sees and changes nothing (migration 0015). It shares one password that
 * the admin hands out, so it is never asked to choose its own.
 */
export function needsOwnPassword(level: Level): boolean {
  return level !== 'spectator';
}

export const POSITIONS = [
  'goalkeeper',
  'defender', 'centre_back', 'full_back',
  'midfielder', 'defensive_midfielder', 'central_midfielder', 'attacking_midfielder',
  'forward', 'winger', 'striker',
] as const;

/** Fields an update may contain, per caller level. */
const ADMIN_FIELDS = [
  'full_name', 'title', 'level', 'shirt_number', 'position', 'phone', 'email',
  'is_injured',
] as const;
const COACH_FIELDS = ['full_name', 'shirt_number', 'position', 'phone', 'is_injured'] as const;

export type Caller = { id: string; level: Level };
export type Target = { id: string; level: Level };

export class RuleError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

const forbidden = (message = 'Δεν έχεις δικαίωμα για αυτή την ενέργεια.') =>
  new RuleError(403, 'forbidden', message);
const invalid = (code: string, message: string) => new RuleError(400, code, message);

/** Only admins and coaches may use the function at all. */
export function assertManager(caller: Caller): void {
  if (caller.level !== 'admin' && caller.level !== 'coach') throw forbidden();
}

/** Admin creates any level; a coach creates players only. */
export function assertCanCreate(caller: Caller, level: Level): void {
  assertManager(caller);
  if (caller.level === 'coach' && level !== 'player') {
    throw forbidden('Ο προπονητής μπορεί να δημιουργήσει μόνο παίκτες.');
  }
}

/** Admin edits anyone; a coach edits players other than themselves. */
export function assertCanManage(caller: Caller, target: Target): void {
  assertManager(caller);
  if (caller.level === 'admin') return;
  if (target.level !== 'player' || target.id === caller.id) {
    throw forbidden('Ο προπονητής μπορεί να διαχειριστεί μόνο παίκτες.');
  }
}

/** Hard delete: admins only, never themselves. */
export function assertCanDelete(caller: Caller, target: Target): void {
  if (caller.level !== 'admin') {
    throw forbidden('Μόνο ο διαχειριστής μπορεί να διαγράψει μέλος.');
  }
  if (target.id === caller.id) {
    throw forbidden('Δεν μπορείς να διαγράψεις τον εαυτό σου.');
  }
}

/** Deactivating yourself would lock you out. */
export function assertCanSetActive(caller: Caller, target: Target): void {
  assertCanManage(caller, target);
  if (target.id === caller.id) {
    throw forbidden('Δεν μπορείς να απενεργοποιήσεις τον εαυτό σου.');
  }
}

export function allowedFields(caller: Caller): readonly string[] {
  return caller.level === 'admin' ? ADMIN_FIELDS : COACH_FIELDS;
}

export type MemberInput = {
  email?: string;
  full_name?: string;
  title?: string | null;
  level?: Level;
  shirt_number?: number | null;
  position?: string | null;
  phone?: string | null;
  is_injured?: boolean;
};

const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

/**
 * Validates and normalises member fields. For a coach, fields they may not
 * set are rejected. Returns only the fields to write.
 */
export function cleanMemberInput(
  caller: Caller,
  input: MemberInput,
  { creating }: { creating: boolean },
): MemberInput {
  const allowed = new Set<string>(allowedFields(caller));
  if (creating) allowed.add('email');
  if (creating && caller.level === 'coach') allowed.add('level');

  const out: MemberInput = {};
  for (const [key, value] of Object.entries(input)) {
    if (value === undefined) continue;
    if (!allowed.has(key)) {
      throw forbidden(`Δεν μπορείς να αλλάξεις το πεδίο «${key}».`);
    }
    (out as Record<string, unknown>)[key] = value;
  }

  if (out.email !== undefined) {
    out.email = String(out.email).trim().toLowerCase();
    if (!EMAIL_RE.test(out.email)) throw invalid('invalid_email', 'Το email δεν είναι έγκυρο.');
  } else if (creating) {
    throw invalid('invalid_email', 'Το email είναι υποχρεωτικό.');
  }

  if (out.full_name !== undefined) {
    out.full_name = String(out.full_name).trim();
    if (!out.full_name) throw invalid('invalid_name', 'Το ονοματεπώνυμο είναι υποχρεωτικό.');
  } else if (creating) {
    throw invalid('invalid_name', 'Το ονοματεπώνυμο είναι υποχρεωτικό.');
  }

  if (out.level !== undefined && !LEVELS.includes(out.level)) {
    throw invalid('invalid_level', 'Μη έγκυρος ρόλος.');
  }

  if (out.shirt_number !== undefined && out.shirt_number !== null) {
    const n = Number(out.shirt_number);
    if (!Number.isInteger(n) || n < 1 || n > 99) {
      throw invalid('invalid_shirt_number', 'Ο αριθμός φανέλας πρέπει να είναι από 1 έως 99.');
    }
    out.shirt_number = n;
  }

  if (out.position !== undefined && out.position !== null && out.position !== '') {
    if (!(POSITIONS as readonly string[]).includes(out.position)) {
      throw invalid('invalid_position', 'Μη έγκυρη θέση.');
    }
  } else if (out.position === '') {
    out.position = null;
  }

  for (const key of ['title', 'phone'] as const) {
    if (typeof out[key] === 'string') {
      const trimmed = (out[key] as string).trim();
      out[key] = trimmed === '' ? null : trimmed;
    }
  }

  return out;
}

/** 12 characters without look-alikes (no 0/O, 1/l/I). */
export function generateTemporaryPassword(randomInt: (max: number) => number): string {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
  let out = '';
  for (let i = 0; i < 12; i++) out += alphabet[randomInt(alphabet.length)];
  return out;
}
