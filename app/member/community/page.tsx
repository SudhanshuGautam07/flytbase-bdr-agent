import { Community } from '../../community';
export const dynamic = 'force-dynamic';
export default async function Page({searchParams}:{searchParams:Promise<{error?:string;success?:string}>}) { return <Community role="member" params={await searchParams}/>; }
