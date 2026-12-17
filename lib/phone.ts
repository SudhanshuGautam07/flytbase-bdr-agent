// Supabase stores E.164 phone numbers as digits without '+'. Restrict to India for now.
export function normalizePhone(value: string): string | null {
 const compact=value.trim().replace(/[\s()-]/g,'');
 if (/^[6-9]\d{9}$/.test(compact)) return '91'+compact;
 if (/^\+?91[6-9]\d{9}$/.test(compact)) return compact.replace(/^\+/, '');
 return null;
}
