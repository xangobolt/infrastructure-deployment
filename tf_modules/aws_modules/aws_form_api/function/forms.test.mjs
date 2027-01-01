import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createHandler } from './forms.mjs';

const good = { kind: 'submission', email: 'a@example.com', answers: { 'What would you build?': 'A tool' } };
const post = (data) => ({ body: typeof data === 'string' ? data : JSON.stringify(data) });

function setup({ saveFails, notifyFails } = {}) {
  const saved = [];
  const notified = [];
  const handler = createHandler({
    save: async (entry) => { if (saveFails) throw new Error('down'); saved.push(entry); },
    notify: async (entry) => { if (notifyFails) throw new Error('down'); notified.push(entry); },
    now: () => new Date(0),
    newId: () => 'id-1',
  });
  return { handler, saved, notified };
}

function captureErrors(t) {
  const lines = [];
  t.mock.method(console, 'error', (...parts) => lines.push(parts.join(' ')));
  return lines;
}

test('saves and emails a submission', async () => {
  const { handler, saved, notified } = setup();
  assert.equal((await handler(post(good))).statusCode, 200);
  assert.deepEqual(saved, [{ ...good, createdAt: '1970-01-01T00:00:00.000Z', id: 'id-1' }]);
  assert.equal(notified.length, 1);
});

test('reads a base64 body', async () => {
  const { handler, saved } = setup();
  await handler({ isBase64Encoded: true, body: Buffer.from(JSON.stringify(good)).toString('base64') });
  assert.equal(saved.length, 1);
});

test('saves a newsletter sign-up without emailing', async () => {
  const { handler, saved, notified } = setup();
  assert.equal((await handler(post({ kind: 'newsletter', email: 'a@example.com' }))).statusCode, 200);
  assert.equal(saved.length, 1);
  assert.equal(notified.length, 0);
});

test('quietly drops bots', async () => {
  const { handler, saved } = setup();
  assert.equal((await handler(post({ ...good, fax: '123' }))).statusCode, 200);
  assert.equal(saved.length, 0);
});

test('keeps the submission when the email fails', async (t) => {
  const errors = captureErrors(t);
  const { handler, saved } = setup({ notifyFails: true });
  assert.equal((await handler(post(good))).statusCode, 200);
  assert.equal(saved.length, 1);
  assert.match(errors[0], /^FORM_ERROR notify id-1/);
});

test('reports a failed save, without logging what was written', async (t) => {
  const errors = captureErrors(t);
  const { handler, notified } = setup({ saveFails: true });
  assert.equal((await handler(post(good))).statusCode, 500);
  assert.equal(notified.length, 0);
  assert.match(errors[0], /^FORM_ERROR save/);
  assert.doesNotMatch(errors[0], /A tool|a@example/);
});

const bad = {
  'no body': undefined,
  'not JSON': 'hello',
  'null': 'null',
  'unknown kind': { ...good, kind: 'other' },
  'no email': { ...good, email: undefined },
  'two emails': { ...good, email: 'a@example.com,b@example.com' },
  'line break in email': { ...good, email: 'a@example.com\nBcc: b@example.com' },
  'no answers': { ...good, answers: {} },
  'answers as a list': { ...good, answers: ['x'] },
  'answer that is not text': { ...good, answers: { a: 1 } },
  'very long answer': { ...good, answers: { a: 'x'.repeat(2001) } },
  'too many answers': { ...good, answers: Object.fromEntries(Array.from({ length: 21 }, (_, i) => [i, 'x'])) },
  'huge body': 'x'.repeat(20_001),
};
for (const [name, data] of Object.entries(bad)) {
  test(`rejects: ${name}`, async () => {
    const { handler, saved } = setup();
    assert.equal((await handler(data === undefined ? {} : post(data))).statusCode, 400);
    assert.equal(saved.length, 0);
  });
}
