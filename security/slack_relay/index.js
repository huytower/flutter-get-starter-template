'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');

const { parseRequest, createLimiter } = require('./relay');

// One Slack Incoming Webhook per channel. Set each with
// `firebase functions:secrets:set <NAME>`; they never reach the app.
const webhooks = {
  feedback: defineSecret('SLACK_FEEDBACK_WEBHOOK_URL'),
  crash: defineSecret('SLACK_CRASH_WEBHOOK_URL'),
};

const allow = createLimiter();

/**
 * Posts a message of the app to Slack. Only calls carrying a valid App Check
 * token (this app, on a genuine device) are served.
 */
exports.relaySlack = onCall(
  {
    region: 'asia-southeast1',
    enforceAppCheck: true,
    maxInstances: 3,
    secrets: Object.values(webhooks),
  },
  async (request) => {
    let message;
    try {
      message = parseRequest(request.data);
    } catch (e) {
      throw new HttpsError('invalid-argument', e.message);
    }
    if (!allow()) throw new HttpsError('resource-exhausted', 'slow down');

    const response = await fetch(webhooks[message.channel].value().trim(), {
      method: 'POST',
      headers: { 'content-type': 'application/json; charset=utf-8' },
      body: JSON.stringify({ text: message.text }),
    });
    if (!response.ok) {
      logger.error('Slack refused the message', { status: response.status });
      throw new HttpsError('unavailable', 'slack refused the message');
    }
    return { ok: true };
  },
);
