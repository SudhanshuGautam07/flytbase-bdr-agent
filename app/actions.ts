'use server';
import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { configured, supabase } from '@/lib/supabase';
import { normalizePhone } from '@/lib/phone';
import { requireRole, home, type Role } from '@/lib/auth';

export async function signIn(form: FormData) {
  if (!configured()) redirect('/login?notice=setup');
  const phone=normalizePhone(String(form.get('phone') || '')); const password=String(form.get('password') || '');
  if (!phone || !password) redirect('/login?notice=invalid');
  const db=await supabase(); const {data:authData,error}=await db.auth.signInWithPassword({phone,password});
  if (error || !authData.user) redirect('/login?notice=invalid');
  const {data,error:profileError}=await db.from('profiles').select('role').eq('id',authData.user.id).maybeSingle();
  if (profileError) { await db.auth.signOut({scope:'local'}); redirect('/login?notice=service'); }
  if (!data || !(data.role in home)) { await db.auth.signOut(); redirect('/login?notice=profile'); }
  redirect(home[data.role as Role]);
}
export async function signOut() { if(configured()) { const db=await supabase(); await db.auth.signOut(); } redirect('/login'); }
export async function addBusiness(form: FormData) {
  const {db}=await requireRole('super_admin');
  const name=String(form.get('name')||'').trim(); const category=String(form.get('category')||'');
  if(name.length<2 || name.length>120 || !['library','gym','coaching'].includes(category)) redirect('/admin?error=validation');
  const {error}=await db.from('businesses').insert({name,category});
  if(error) redirect('/admin?error=save');
  revalidatePath('/admin'); redirect('/admin?success=business');
}
export async function addMember(form: FormData) {
  const {db,profile}=await requireRole('owner');
  const name=String(form.get('name')||'').trim(); const phone=String(form.get('phone')||'').trim();
  if(!profile.business_id || name.length<2 || name.length>120 || phone.length>30) redirect('/owner?error=validation');
  const {error}=await db.from('members').insert({business_id:profile.business_id,full_name:name,phone:phone || null});
  if(error) redirect('/owner?error=save');
  revalidatePath('/owner'); redirect('/owner?success=member');
}

export async function createTicket(form: FormData) {
  const { ticketInput } = await import('@/lib/validation');
  const {db,profile} = await requireRole('member');
  const input = ticketInput(String(form.get('subject') || ''), String(form.get('description') || ''));
  if (!input || !profile.business_id) redirect('/member/problems?error=validation');
  const {error} = await db.from('support_tickets').insert({...input,business_id:profile.business_id});
  if (error) redirect('/member/problems?error=save');
  revalidatePath('/member/problems'); redirect('/member/problems?success=ticket');
}
export async function replyToTicket(form: FormData) {
  const {session} = await import('@/lib/auth');
  const {replyInput,uuid} = await import('@/lib/validation');
  const {db,profile} = await session();
  if (profile.role !== 'owner' && profile.role !== 'member') redirect('/admin');
  const path = profile.role === 'owner' ? '/owner/problems' : '/member/problems';
  const ticketId = String(form.get('ticket_id') || '');
  const body = replyInput(String(form.get('body') || ''));
  if (!body || !uuid(ticketId)) redirect(`${path}?error=validation`);
  const {error} = await db.from('support_replies').insert({ticket_id:ticketId,body});
  if (error) redirect(`${path}?error=save`);
  revalidatePath(path); redirect(`${path}?success=reply`);
}
export async function updateTicketStatus(form: FormData) {
  const {uuid,ticketStatus} = await import('@/lib/validation');
  const {db} = await requireRole('owner');
  const id = String(form.get('ticket_id') || ''), status = String(form.get('status') || '');
  if (!uuid(id) || !ticketStatus(status)) redirect('/owner/problems?error=validation');
  // Returning the changed row ensures an RLS-filtered zero-row update is not shown as success.
  const {data,error} = await db.from('support_tickets').update({status}).eq('id',id).select('id').maybeSingle();
  if (error || !data) redirect('/owner/problems?error=save');
  revalidatePath('/owner/problems'); redirect('/owner/problems?success=status');
}

export async function updateBusinessStatus(form: FormData) {
  const {uuid} = await import('@/lib/validation');
  const {db} = await requireRole('super_admin');
  const id = String(form.get('id') || ''), status = String(form.get('status') || '');
  if (!uuid(id) || !['active','inactive','suspended'].includes(status)) redirect('/admin?error=validation');
  const {data,error} = await db.from('businesses').update({status}).eq('id',id).select('id').maybeSingle();
  if (error || !data) redirect('/admin?error=save');
  revalidatePath('/admin'); redirect('/admin?success=status');
}
export async function updateMemberStatus(form: FormData) {
  const {uuid} = await import('@/lib/validation');
  const {db,profile} = await requireRole('owner');
  const id = String(form.get('id') || ''), status = String(form.get('status') || '');
  if (!profile.business_id || !uuid(id) || !['active','inactive'].includes(status)) redirect('/owner?error=validation');
  const {data,error} = await db.from('members').update({status}).eq('id',id).eq('business_id',profile.business_id).select('id').maybeSingle();
  if (error || !data) redirect('/owner?error=save');
  revalidatePath('/owner'); redirect('/owner?success=status');
}

export async function recordAttendance(form: FormData) {
  const {uuid,dateInput} = await import('@/lib/validation');
  const {db,profile} = await requireRole('owner');
  const member_id=String(form.get('member_id') || ''), attendance_date=String(form.get('attendance_date') || '');
  if (!profile.business_id || !uuid(member_id) || !dateInput(attendance_date)) redirect('/owner/operations?error=validation');
  const {error}=await db.from('attendance_records').insert({business_id:profile.business_id,member_id,attendance_date});
  if(error) redirect(`/owner/operations?error=${error.code==='23505'?'duplicate':'save'}`);
  revalidatePath('/owner/operations'); redirect('/owner/operations?success=attendance');
}
export async function recordMemberPayment(form: FormData) {
  const {uuid,dateInput,rupeesToPaise} = await import('@/lib/validation');
  const {db,profile} = await requireRole('owner');
  const member_id=String(form.get('member_id') || ''), paid_on=String(form.get('paid_on') || ''), note=String(form.get('note')||'').trim();
  const amount_paise=rupeesToPaise(String(form.get('amount')||''));
  if(!profile.business_id || !uuid(member_id) || !dateInput(paid_on) || !amount_paise || note.length>300) redirect('/owner/operations?error=validation');
  const {error}=await db.from('member_payments').insert({business_id:profile.business_id,member_id,paid_on,amount_paise,note:note||null});
  if(error) redirect('/owner/operations?error=save');
  revalidatePath('/owner/operations'); redirect('/owner/operations?success=payment');
}

export async function signUp(form: FormData) {
  if (!configured()) redirect('/signup?notice=setup');
  const phone=normalizePhone(String(form.get('phone')||'')), password=String(form.get('password')||'');
  if (!phone || password.length<12 || password.length>128) redirect('/signup?notice=invalid');
  const db=await supabase();
  // Do not replace or sign out an existing admin/owner/member session.
  const {data:{user:existingUser}}=await db.auth.getUser();
  if(existingUser) redirect('/signup?notice=already-signed-in');
  const {data,error}=await db.auth.signUp({phone,password});
  if(error || !data.session) redirect('/signup?notice=error');
  await db.auth.signOut(); redirect('/signup?notice=created');
}
export async function setupAdmin(form: FormData) {
  if (!configured()) redirect('/setup?notice=setup');
  const phone=normalizePhone(String(form.get('phone')||'')),password=String(form.get('password')||''),display_name=String(form.get('name')||'').trim(),setup_code=String(form.get('code')||'').trim();
  if(!phone || password.length<12 || password.length>128 || display_name.length<1 || display_name.length>120 || !/^[0-9a-f]{64}$/.test(setup_code)) redirect('/setup?notice=invalid');
  const db=await supabase();
  let {data,error}=await db.auth.signUp({phone,password});
  if(error || !data.session) { const result=await db.auth.signInWithPassword({phone,password}); data=result.data; error=result.error; }
  if(error || !data.session) redirect('/setup?notice=error');
  const claimed=await db.rpc('claim_initial_admin',{setup_code,display_name});
  if(claimed.error) { await db.auth.signOut(); redirect('/setup?notice=error'); }
  redirect('/admin');
}
export async function assignOwner(form: FormData) {
  const {uuid}=await import('@/lib/validation'); const {db}=await requireRole('super_admin');
  const target_business=String(form.get('business_id')||''), target_phone=normalizePhone(String(form.get('phone')||'')), target_name=String(form.get('name')||'').trim();
  if(!uuid(target_business)||!target_phone||!target_name||target_name.length>120) redirect('/admin?error=validation');
  const {error}=await db.rpc('assign_owner_phone',{target_business,target_phone,target_name});
  if(error) {
    const reason=error.code==='P1001'?'owner-not-found':error.code==='P1002'||error.code==='23505'?'owner-assigned':error.code==='P1003'?'business-inactive':'assignment';
    redirect(`/admin?error=${reason}`);
  }
  revalidatePath('/admin'); redirect('/admin?success=owner');
}
export async function assignMember(form: FormData) {
  const {uuid}=await import('@/lib/validation'); const {db}=await requireRole('owner');
  const target_member=String(form.get('member_id')||''),target_phone=normalizePhone(String(form.get('phone')||''));
  if(!uuid(target_member)||!target_phone) redirect('/owner?error=validation');
  const {error}=await db.rpc('assign_member_phone',{target_member,target_phone});
  if(error) redirect('/owner?error=assignment');
  revalidatePath('/owner'); redirect('/owner?success=linked');
}

export async function startPrivateConversation(form:FormData) {
  const {session}=await import('@/lib/auth'); const {uuid}=await import('@/lib/validation');
  const {db,profile}=await session(); const path=profile.role==='super_admin'?'/admin/messages':profile.role==='owner'?'/owner/messages':'/member/messages';
  const target=String(form.get('target')||'');
  if(!uuid(target)) redirect(`${path}?error=validation`);
  const {data,error}=await db.rpc('start_private_conversation',{target});
  if(error||!data) redirect(`${path}?error=save`);
  revalidatePath(path); redirect(`${path}?conversation=${data}`);
}
export async function sendPrivateMessage(form:FormData) {
  const {session}=await import('@/lib/auth'); const {uuid,replyInput}=await import('@/lib/validation');
  const {db,profile}=await session(); const path=profile.role==='super_admin'?'/admin/messages':profile.role==='owner'?'/owner/messages':'/member/messages';
  const conversation_id=String(form.get('conversation_id')||''),body=replyInput(String(form.get('body')||''));
  if(!uuid(conversation_id)||!body) redirect(`${path}?error=validation`);
  const {error}=await db.from('private_messages').insert({conversation_id,body});
  if(error) redirect(`${path}?error=save&conversation=${conversation_id}`);
  revalidatePath(path); redirect(`${path}?success=message&conversation=${conversation_id}`);
}
export async function postCommunityMessage(form:FormData) {
  const {session}=await import('@/lib/auth'); const {replyInput}=await import('@/lib/validation');
  const {db,profile}=await session(); if(profile.role!=='owner'&&profile.role!=='member') redirect('/admin');
  const path=profile.role==='owner'?'/owner/community':'/member/community',body=replyInput(String(form.get('body')||''));
  if(!profile.business_id||!body) redirect(`${path}?error=validation`);
  const {error}=await db.from('community_messages').insert({business_id:profile.business_id,body});
  if(error) redirect(`${path}?error=save`); revalidatePath(path); redirect(`${path}?success=message`);
}
export async function hideCommunityMessage(form:FormData) {
  const {uuid}=await import('@/lib/validation'); const {db}=await requireRole('owner'); const id=String(form.get('id')||'');
  if(!uuid(id)) redirect('/owner/community?error=validation');
  const {error}=await db.rpc('hide_community_message',{target:id});
  if(error) redirect('/owner/community?error=save'); revalidatePath('/owner/community'); redirect('/owner/community?success=hidden');
}

// The invitation is a private bearer link. The secret is sent in a fragment,
// never in server URLs, and only its hash is retained in the database.
export async function createOwnerInvite(_previous:{secret?:string;error?:string},form:FormData):Promise<{secret?:string;error?:string}> {
  const {uuid}=await import('@/lib/validation');
  const {randomBytes,createHash}=await import('node:crypto');
  const {db}=await requireRole('super_admin');
  const target_business=String(form.get('business_id')||''),target_name=String(form.get('name')||'').trim();
  if(!uuid(target_business)||target_name.length<1||target_name.length>120) return {error:'Select an active business and enter the owner’s name.'};
  const secret=randomBytes(32).toString('hex');
  const secret_hash=createHash('sha256').update(secret).digest('hex');
  const {error}=await db.rpc('create_owner_invitation',{target_business,target_name,secret_hash});
  if(error) return {error:'Could not create invitation. Check that the business is active and try again.'};
  return {secret};
}
export async function joinOwner(_previous:{error?:string},form:FormData):Promise<{error?:string}> {
  if(!configured()) return {error:'Account setup is unavailable. Please contact your administrator.'};
  const phone=normalizePhone(String(form.get('phone')||'')),password=String(form.get('password')||''),secret=String(form.get('secret')||'');
  if(!phone||password.length<12||password.length>128||!/^[a-f0-9]{64}$/.test(secret)) return {error:'Check the complete invitation link, Indian mobile number and password (at least 12 characters).'};
  const db=await supabase();
  const {data:{user:existing}}=await db.auth.getUser();
  if(existing) return {error:'Another account is signed in here. Open this invitation in a private browser window or sign out first.'};
  const login=await db.auth.signInWithPassword({phone,password});
  let hasSession=!login.error && !!login.data.session;
  if(!hasSession) { const signup=await db.auth.signUp({phone,password}); hasSession=!signup.error && !!signup.data.session; }
  if(!hasSession) return {error:'Could not sign in or create the account. If you registered before, use the same number and password. Otherwise choose a new number and password.'};
  const claim=await db.rpc('claim_owner_invitation',{secret});
  if(claim.error) {await db.auth.signOut({scope:'local'});return {error:claim.error.code==='P1002'?'This account already has a role. Sign in normally or contact your admin.':'Invitation could not be used. It may have expired, already been used, or the business may be inactive. Ask your admin for a new link.'};}
  redirect('/owner');
}
