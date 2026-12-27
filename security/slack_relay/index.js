'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const { parseRequest, createLimiter, deliverMessage } = require('./relay');

const webhooks = {
  feedback: defineSecret('SLACK_FEEDBACK_WEBHOOK_URL'),
  crash: defineSecret('SLACK_CRASH_WEBHOOK_URL'),
};
const allow = createLimiter();

// deliverMessage retains normal TLS verification, rejects redirects and applies
// a ten-second timeout. Only server-configured secrets determine the destination.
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
    } catch (error) {
      throw new HttpsError('invalid-argument', error.message);
    }
    if (!allow()) throw new HttpsError('resource-exhausted', 'slow down');
    try {
      await deliverMessage(message, webhooks[message.channel].value());
    } catch (_) {
      logger.error('Slack delivery unavailable');
      throw new HttpsError('unavailable', 'slack delivery unavailable');
    }
    return { ok: true };
  },
);
