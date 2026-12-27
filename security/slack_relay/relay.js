'use strict';

// Pure parts of the Slack relay, kept apart from the Firebase wiring so they
// can be tested without it.

const CHANNELS = ['feedback', 'crash'];
const MAX_TEXT_LENGTH = 3500;
const WINDOW_MS = 60 * 1000;
const MAX_PER_WINDOW = 30;

/**
 * Checks a request body. Returns `{channel, text}` or throws an Error whose
 * message says what is wrong.
 */
function parseRequest(data) {
  const channel = data && data.channel;
  const text = data && data.text;
  if (!CHANNELS.includes(channel)) throw new Error('unknown channel');
  if (typeof text !== 'string' || text.trim() === '') {
    throw new Error('text is required');
  }
  if (text.length > MAX_TEXT_LENGTH) throw new Error('text is too long');
  return { channel, text };
}

/**
 * A fixed-window counter, one per function instance: a backstop against a
 * client that loops, on top of App Check and `maxInstances`.
 */
function createLimiter(now = () => Date.now()) {
  let windowStart = now();
  let count = 0;
  return function allow() {
    const t = now();
    if (t - windowStart >= WINDOW_MS) {
      windowStart = t;
      count = 0;
    }
    count += 1;
    return count <= MAX_PER_WINDOW;
  };
}

async function deliverMessage(message, webhook, post = fetch) {
  const response = await post(webhook.trim(), {
    method: 'POST',
    redirect: 'error',
    signal: AbortSignal.timeout(10000),
    headers: {'content-type': 'application/json; charset=utf-8'},
    body: JSON.stringify({text: message.text}),
  });
  if (!response.ok) throw new Error('slack refused the message');
}

module.exports = { CHANNELS, MAX_TEXT_LENGTH, MAX_PER_WINDOW, parseRequest, createLimiter, deliverMessage };
