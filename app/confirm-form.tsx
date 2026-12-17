'use client';
import type { ReactNode } from 'react';
export function ConfirmForm({action,children,message}:{action:(form:FormData)=>Promise<void>;children:ReactNode;message:string}) {
 return <form action={action} onSubmit={e=>{if(!window.confirm(message)) e.preventDefault();}}>{children}</form>;
}
