export const dynamic = 'force-dynamic';
import { Operations } from '@/app/operations';
export default async function Page({searchParams}:{searchParams:Promise<{error?:string;success?:string}>}) { return <Operations role="member" params={await searchParams}/>; }
