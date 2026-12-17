export function ticketInput(subject: string, description: string) {
  const cleanSubject = subject.trim();
  const cleanDescription = description.trim();
  if (cleanSubject.length < 3 || cleanSubject.length > 120 || cleanDescription.length < 3 || cleanDescription.length > 4000) return null;
  return {subject:cleanSubject, description:cleanDescription};
}
export function replyInput(body: string) {
  const clean = body.trim();
  return clean.length >= 1 && clean.length <= 4000 ? clean : null;
}
export function ticketStatus(status: string): status is 'open'|'in_progress'|'resolved' {
  return status === 'open' || status === 'in_progress' || status === 'resolved';
}
export function uuid(value: string) { return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value); }
export function dateInput(value: string) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().slice(0,10) === value;
}
export function rupeesToPaise(value: string): number | null {
  const cleaned=value.trim();
  if (!/^\d{1,7}(?:\.\d{1,2})?$/.test(cleaned)) return null;
  const [whole,fraction=''] = cleaned.split('.');
  const paise=Number(whole)*100+Number(fraction.padEnd(2,'0'));
  return paise>0 && paise<=100000000 ? paise : null;
}
