export const dynamic = 'force-dynamic';
import { Problems } from '@/app/problems';
export default async function Page({searchParams}:{searchParams:Promise<{error?:string;success?:string}>}) { return <Problems role="owner" params={await searchParams}/>; }
