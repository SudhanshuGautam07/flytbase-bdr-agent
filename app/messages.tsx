import { MessageSquareText } from 'lucide-react';
import { startPrivateConversation, sendPrivateMessage } from './actions';
import { Feedback, Heading, Shell } from './ui';
import { requireRole, type Role } from '@/lib/auth';

type Contact={id:string;full_name:string;relation:string;business_name:string|null};
type Conversation={id:string;owner_id:string;counterpart_id:string;created_at:string};
type Message={id:string;conversation_id:string;author_id:string;body:string;created_at:string};
export async function Messages({role,params}:{role:Role;params:{error?:string;success?:string;conversation?:string}}) {
 const {db,profile}=await requireRole(role);
 const [contactResult,conversationResult]=await Promise.all([
  db.rpc('private_message_contacts'),
  db.from('private_conversations').select('id,owner_id,counterpart_id,created_at').order('created_at',{ascending:false}).limit(100)
 ]);
 const contacts=(contactResult.data||[]) as Contact[],conversations=(conversationResult.data||[]) as Conversation[];
 const selected=conversations.find(c=>c.id===params.conversation) || conversations[0];
 const messageResult=selected ? await db.from('private_messages').select('id,conversation_id,author_id,body,created_at').eq('conversation_id',selected.id).order('created_at',{ascending:false}).order('id',{ascending:false}).limit(100) : {data:[],error:null};
 const messages=((messageResult.data||[]) as Message[]).reverse();
 const base=role==='super_admin'?'/admin/messages':role==='owner'?'/owner/messages':'/member/messages';
 const person=(c:Conversation)=>contacts.find(x=>x.id===(c.owner_id===profile.id?c.counterpart_id:c.owner_id));
 return <Shell role={role} name={profile.full_name} active="messages"><Heading eyebrow="PRIVATE MESSAGES" title="Conversations" description="Private text messages between you and each contact."/><Feedback {...params}/>{(contactResult.error||conversationResult.error||messageResult.error)&&<div className="alert">Messages could not be loaded. Please try again or contact support.</div>}<div className="section-grid"><div className="ticket-list"><section className="panel ticket"><div className="panel-header"><div><span className="eyebrow">YOUR MESSAGES</span><h2>{selected ? person(selected)?.full_name || 'Conversation' : 'Select a conversation'}</h2><p>{selected?'Only the two participants can view these messages.':'Start a conversation using the form.'}</p></div><MessageSquareText size={20}/></div>{selected&&<><div className="replies">{messages.length===0&&<p className="muted">No messages yet. Say hello.</p>}{messages.map(m=><div className="reply" key={m.id}><div><b>{m.author_id===profile.id?'You':person(selected)?.full_name||'Other participant'}</b><span>{new Date(m.created_at).toLocaleString('en-IN',{dateStyle:'medium',timeStyle:'short'})}</span></div><p>{m.body}</p></div>)}</div><form action={sendPrivateMessage} className="reply-form"><input type="hidden" name="conversation_id" value={selected.id}/><label className="sr-only" htmlFor="message-body">Message</label><textarea id="message-body" name="body" required maxLength={4000} placeholder="Write a message…"/><button className="button primary">Send message ↗</button></form><p className="form-foot">Showing up to the latest 100 messages. Refresh to see new messages.</p></>}</section></div><aside className="right-column"><section className="panel add-panel"><span className="eyebrow">START A CONVERSATION</span><h2>New message</h2><form action={startPrivateConversation} className="form-stack compact"><label>Contact<select name="target" required defaultValue=""><option value="" disabled>Select contact</option>{contacts.map(c=><option key={c.id} value={c.id}>{c.full_name} · {c.relation.replace('_',' ')}{c.business_name?' · '+c.business_name:''}</option>)}</select></label><button className="button primary" disabled={!contacts.length}>Open conversation ↗</button></form></section><section className="panel add-panel"><span className="eyebrow">HISTORY</span><h2>Conversations</h2>{conversations.length===0?<p>No conversations yet.</p>:<div className="conversation-links">{conversations.map(c=><a key={c.id} className={selected?.id===c.id?'current':''} href={`${base}?conversation=${c.id}`}>{person(c)?.full_name||'Conversation'} <span>↗</span></a>)}</div>}</section></aside></div></Shell>;
}
