'use client';
import type { ReactNode } from 'react';
export function StatusForm({action,children}:{action:(form:FormData)=>Promise<void>;children:ReactNode}) {
 return <form action={action} className="inline-status" onSubmit={(event)=>{ const data=new FormData(event.currentTarget); const status=String(data.get('status')); if (status!=='active' && !window.confirm(`Change status to ${status}?`)) event.preventDefault(); }}>{children}</form>;
}
