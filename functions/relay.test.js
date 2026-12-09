'use strict';

const test = require('node:test');
const assert = require('node:assert');

const { parseRequest, createLimiter, MAX_TEXT_LENGTH, MAX_PER_WINDOW } = require('./relay');

test('accepts a message for a known channel', () => {
  assert.deepStrictEqual(parseRequest({ channel: 'crash', text: 'boom' }), {
    channel: 'crash',
    text: 'boom',
  });
});

test('refuses an unknown channel, an empty text and an oversized text', () => {
  assert.throws(() => parseRequest({ channel: 'general', text: 'hi' }), /channel/);
  assert.throws(() => parseRequest({ channel: 'crash', text: '   ' }), /required/);
  assert.throws(() => parseRequest({ channel: 'crash' }), /required/);
  assert.throws(() => parseRequest(null), /channel/);
  assert.throws(
    () => parseRequest({ channel: 'crash', text: 'x'.repeat(MAX_TEXT_LENGTH + 1) }),
    /too long/,
  );
});

test('the limiter allows a burst up to the cap, then a new window', () => {
  let t = 0;
  const allow = createLimiter(() => t);
  for (let i = 0; i < MAX_PER_WINDOW; i++) assert.ok(allow());
  assert.strictEqual(allow(), false);
  t += 61 * 1000;
  assert.ok(allow());
});
