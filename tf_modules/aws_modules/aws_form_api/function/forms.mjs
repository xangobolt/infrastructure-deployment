// Checks a form post, saves it, then emails it. index.mjs connects `save` and `notify` to AWS.
const EMAIL = /^[^\s@,;<>"]+@[^\s@,;<>"]+\.[^\s@,;<>"]+$/;
const reply = (statusCode, message) => ({
  statusCode,
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ message }),
});

export function parse(event) {
  const body = event.isBase64Encoded ? Buffer.from(event.body ?? '', 'base64').toString('utf8') : (event.body ?? '');
  if (body.length > 20_000) return null;

  let data;
  try {
    data = JSON.parse(body);
  } catch {
    return null;
  }
  if (!data || typeof data !== 'object') return null;

  const { kind, email, answers = {}, fax = '' } = data;
  if (kind !== 'submission' && kind !== 'newsletter') return null;
  if (typeof email !== 'string' || email.length > 254 || !EMAIL.test(email)) return null;
  if (!answers || typeof answers !== 'object' || Array.isArray(answers)) return null;

  const entries = Object.entries(answers);
  if (entries.length > 20 || (kind === 'submission' && entries.length === 0)) return null;
  if (entries.some(([question, answer]) => question.length > 200 || typeof answer !== 'string' || answer.length > 2000)) return null;

  return { kind, email, answers, isBot: fax !== '' };
}

export function createHandler({ save, notify, now = () => new Date(), newId = () => crypto.randomUUID() }) {
  return async (event) => {
    const form = parse(event);
    if (!form) return reply(400, 'Please check the form and try again.');
    // People can't see the "fax" field, so only bots fill it in. Don't tell them they were caught.
    if (form.isBot) return reply(200, 'Received');

    const entry = { kind: form.kind, email: form.email, answers: form.answers, createdAt: now().toISOString(), id: newId() };
    try {
      await save(entry);
    } catch (error) {
      // FORM_ERROR sets off the alarm in alarm.tf. Never log what people wrote.
      console.error('FORM_ERROR save', error.name);
      return reply(500, 'Something went wrong. Please try again.');
    }

    if (entry.kind === 'submission') {
      try {
        await notify(entry);
      } catch (error) {
        // It's saved, so the visitor is done. The alarm tells XMG to look in the table.
        console.error('FORM_ERROR notify', entry.id, error.name);
      }
    }
    return reply(200, 'Received');
  };
}
