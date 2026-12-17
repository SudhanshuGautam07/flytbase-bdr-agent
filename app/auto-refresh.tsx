'use client';
import { useEffect } from 'react';
import { useRouter } from 'next/navigation';
// Poll only while this tab is visible and the user isn't typing. This isn't
// Supabase Realtime; the server still enforces authorization on every refresh.
export function AutoRefresh({interval=20000}:{interval?:number}) {
 const router=useRouter();
 useEffect(()=>{
  const timer=window.setInterval(()=>{
   const active=document.activeElement;
   // Preserve unsent drafts even if focus has moved to another element.
   if(document.visibilityState!=='visible'||Array.from(document.querySelectorAll('textarea')).some(field=>field.value.trim().length>0)||(active instanceof HTMLElement && (active.isContentEditable || ['INPUT','TEXTAREA','SELECT'].includes(active.tagName)))) return;
   router.refresh();
  },interval);
  return ()=>window.clearInterval(timer);
 },[interval,router]);
 return null;
}
