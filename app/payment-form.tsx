'use client';
import type {ReactNode} from 'react';
export function PaymentForm({action,children}:{action:(form:FormData)=>Promise<void>;children:ReactNode}) {
 return <form action={action} className="form-stack compact" onSubmit={event=>{if(!window.confirm('Confirm that this offline payment has been received? This record cannot be edited in the app.')) event.preventDefault();}}>{children}</form>;
}
