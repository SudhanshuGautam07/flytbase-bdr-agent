import { Messages } from '../../messages';
export const dynamic = 'force-dynamic';
export default async function Page({searchParams}:{searchParams:Promise<{error?:string;success?:string;conversation?:string}>}) { return <Messages role="member" params={await searchParams}/>; }
