// The AWS SDK is part of the Lambda runtime, so there is nothing to install.
import { DynamoDBClient, PutItemCommand } from '@aws-sdk/client-dynamodb';
import { SESv2Client, SendEmailCommand } from '@aws-sdk/client-sesv2';
import { createHandler } from './forms.mjs';

const { SUBMISSIONS_TABLE, SUBSCRIBERS_TABLE, FROM_EMAIL, NOTIFY_EMAIL } = process.env;
const database = new DynamoDBClient({});
const mail = new SESv2Client({});

async function save({ kind, id, email, createdAt, answers }) {
  if (kind === 'newsletter') {
    try {
      await database.send(new PutItemCommand({
        TableName: SUBSCRIBERS_TABLE,
        Item: { email: { S: email.toLowerCase() }, createdAt: { S: createdAt } },
        ConditionExpression: 'attribute_not_exists(email)',
      }));
    } catch (error) {
      // Already signed up: keep the original date.
      if (error.name !== 'ConditionalCheckFailedException') throw error;
    }
    return;
  }
  await database.send(new PutItemCommand({
    TableName: SUBMISSIONS_TABLE,
    Item: {
      id: { S: id },
      createdAt: { S: createdAt },
      email: { S: email },
      answers: { M: Object.fromEntries(Object.entries(answers).map(([question, answer]) => [question, { S: answer }])) },
    },
  }));
}

async function notify({ id, email, answers }) {
  if (!FROM_EMAIL) return; // Email is off until the domain is live.
  const text = Object.entries(answers).map(([question, answer]) => `${question}\n${answer}`).join('\n\n');
  await mail.send(new SendEmailCommand({
    FromEmailAddress: FROM_EMAIL,
    Destination: { ToAddresses: [NOTIFY_EMAIL] },
    ReplyToAddresses: [email],
    Content: { Simple: { Subject: { Data: `New submission from ${email}` }, Body: { Text: { Data: `${text}\n\nReference: ${id}` } } } },
  }));
}

export const handler = createHandler({ save, notify });
