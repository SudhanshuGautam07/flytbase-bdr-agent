import { NextResponse, type NextRequest } from 'next/server';
import { configured, supabase } from '@/lib/supabase';
export async function GET(request: NextRequest) {
 const code=request.nextUrl.searchParams.get('code');
 if (!configured() || !code) return NextResponse.redirect(new URL('/login?notice=confirmation-error',request.url));
 const db=await supabase();
 const {error}=await db.auth.exchangeCodeForSession(code);
 if (error) return NextResponse.redirect(new URL('/login?notice=confirmation-error',request.url));
 await db.auth.signOut();
 return NextResponse.redirect(new URL('/login?notice=confirmed',request.url));
}
