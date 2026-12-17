'use client';
import { useActionState, useEffect, useState } from 'react';
import { createOwnerInvite } from './actions';
type Business = {id:string;name:string;status:string};
export function InviteOwnerForm({businesses}:{businesses:Business[]}) {
 const [state,action,pending]=useActionState(createOwnerInvite,{});
 const [url,setUrl]=useState('');
 const [copyStatus,setCopyStatus]=useState('');
 useEffect(()=>{setCopyStatus('');setUrl(state.secret ? `${window.location.origin}/join-owner#${state.secret}` : '');},[state.secret]);
 return <section className="panel add-panel"><span className="eyebrow">OWNER ACCESS</span><h2>Invite an owner</h2><p>Select the business and enter the owner’s name. Share the private link only with that owner. They choose their own mobile number and password—no SMS OTP.</p>
 <form action={action} className="form-stack compact"><label>Business<select name="business_id" required defaultValue=""><option value="" disabled>Select an active business</option>{businesses.filter(b=>b.status==='active').map(b=><option key={b.id} value={b.id}>{b.name} · {b.id.slice(0,8)}</option>)}</select></label><label>Owner name<input name="name" required maxLength={120}/></label><button className="button primary" disabled={pending||!businesses.some(b=>b.status==='active')}>{pending?'Creating…':'Create private invitation ↗'}</button></form>
 {state.error&&<div className="alert" role="alert">{state.error}</div>}{url&&<div className="invite-result"><strong>Private invitation link (valid for 24 hours)</strong><p>Send only to the intended owner. Whoever has this link can claim access. It works once.</p><label htmlFor="invite-link">Copy this link</label><textarea id="invite-link" readOnly value={url} onFocus={e=>e.currentTarget.select()}/><button className="button secondary" type="button" onClick={async()=>{try {if(!navigator.clipboard) throw new Error('unavailable'); await navigator.clipboard.writeText(url); setCopyStatus('Copied. Share it privately.');} catch {setCopyStatus('Select the link above and copy it manually.');}}}>Copy link</button>{copyStatus&&<p role="status">{copyStatus}</p>}<p>If copy does not work, select and copy the link manually. It will disappear when you leave this page.</p></div>}
 </section>;
}
