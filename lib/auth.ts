import { redirect } from 'next/navigation';
import { configured, supabase } from './supabase';
export type Role = 'super_admin' | 'owner' | 'member';
export const home: Record<Role,string> = {super_admin:'/admin',owner:'/owner',member:'/member'};
export async function session() {
  if (!configured()) redirect('/login?notice=setup');
  const db = await supabase();
  const {data:{user},error} = await db.auth.getUser();
  if (error || !user) redirect('/login');
  const {data:profile,error:profileError} = await db.from('profiles').select('id, full_name, role, business_id').eq('id',user.id).maybeSingle();
  if (profileError || !profile) redirect('/login?notice=profile');
  return {db,user,profile: profile as {id:string;full_name:string;role:Role;business_id:string|null}};
}
export async function requireRole(role: Role) {
  const result = await session();
  if (result.profile.role !== role) redirect(home[result.profile.role] || '/login');
  return result;
}
