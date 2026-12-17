import { createServerClient } from '@supabase/ssr';
import { cookies } from 'next/headers';

export function configured() { return !!(process.env.NEXT_PUBLIC_SUPABASE_URL && process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY); }
export async function supabase() {
  const jar = await cookies();
  return createServerClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    cookies: { getAll() { return jar.getAll(); }, setAll(values) { try { values.forEach(({name,value,options}) => jar.set(name,value,options)); } catch { /* Server components cannot write cookies; middleware refreshes them. */ } } }
  });
}
