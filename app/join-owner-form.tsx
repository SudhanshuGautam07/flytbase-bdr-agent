'use client';
import { useActionState, useEffect, useState } from 'react';
import { joinOwner } from './actions';
export function JoinOwnerForm() {
 const [state, action, pending] = useActionState(joinOwner, {});
 const [secret,setSecret]=useState('');
 useEffect(()=>{setSecret(window.location.hash.slice(1));},[]);
 return <form action={action} className="form-stack"><input type="hidden" name="secret" value={secret}/>{!secret&&<div className="alert">Open the complete private invitation link shared by your admin.</div>}{state.error&&<div className="alert" role="alert">{state.error}</div>}<label>Your mobile number<input name="phone" type="tel" required autoComplete="tel" placeholder="10-digit mobile number"/></label><label>Your password<input name="password" type="password" required minLength={12} maxLength={128} autoComplete="current-password"/></label><p className="muted">Already created an account? Enter the same number and password. Otherwise choose a new password of at least 12 characters.</p><button className="button primary" disabled={!secret||pending}>{pending?'Please wait…':'Join business ↗'}</button></form>;
}
