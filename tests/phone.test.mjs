import test from 'node:test';
import assert from 'node:assert/strict';
import { normalizePhone } from '../lib/phone.ts';
test('normalizes Indian mobile numbers and rejects other identifiers',()=>{
 assert.equal(normalizePhone('9876543210'),'919876543210');
 assert.equal(normalizePhone('+91 98765 43210'),'919876543210');
 assert.equal(normalizePhone('919876543210'),'919876543210');
 assert.equal(normalizePhone('1234567890'),null);
 assert.equal(normalizePhone('+19876543210'),null);
});
