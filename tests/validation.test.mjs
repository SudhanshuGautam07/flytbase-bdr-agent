import { test } from 'node:test';
import assert from 'node:assert/strict';
import {ticketInput,replyInput,ticketStatus,uuid,dateInput,rupeesToPaise} from '../lib/validation.ts';
test('ticket validates and trims required fields', () => {
 assert.deepEqual(ticketInput('  Need help  ','  My seat is unavailable  '),{subject:'Need help',description:'My seat is unavailable'});
 for (const [subject,description] of [['  ', 'valid'], ['ok','valid'], ['valid','  '], ['a'.repeat(121),'valid'], ['valid','b'.repeat(4001)]]) assert.equal(ticketInput(subject,description),null);
});
test('reply cannot be blank or too long', () => {
 assert.equal(replyInput('  hello  '),'hello'); assert.equal(replyInput('  '),null); assert.equal(replyInput('x'.repeat(4001)),null);
});
test('status is allowlisted', () => { for (const s of ['open','in_progress','resolved']) assert.equal(ticketStatus(s),true); for(const s of ['closed','OPEN','', 'resolved; delete']) assert.equal(ticketStatus(s),false); });
test('only UUID shaped identifiers accepted', () => { assert.equal(uuid('2fdc8832-2d5e-470c-8fb5-d6370ecff962'),true); for(const v of ['','abc','2fdc8832-2d5e-470c-8fb5-d6370ecff962 extra']) assert.equal(uuid(v),false); });

test('dates and amounts validate without floating point rounding', () => { assert.equal(dateInput('2024-02-29'),true); assert.equal(dateInput('2025-02-29'),false); assert.equal(dateInput('2025-13-01'),false); assert.equal(rupeesToPaise('12.05'),1205); assert.equal(rupeesToPaise('0.01'),1); for(const value of ['0','-1','12.345','1e3','1000000.01']) assert.equal(rupeesToPaise(value),null); });
