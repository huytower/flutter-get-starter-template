import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validateCommand } from './index.mjs';

test('validateCommand accepts valid command', () => {
  const cmd = { request: { schemaVersion: 1, expectedRevision: 0, operation: { kind: 'saveWallet' } } };
  assert.equal(validateCommand(cmd), true);
});

test('validateCommand rejects bad schema', () => {
  const cmd = { request: { schemaVersion: 2, expectedRevision: 0, operation: { kind: 'saveWallet' } } };
  assert.equal(validateCommand(cmd), false);
});

test('validateCommand rejects unknown operation', () => {
  const cmd = { request: { schemaVersion: 1, expectedRevision: 0, operation: { kind: 'dropTable' } } };
  assert.equal(validateCommand(cmd), false);
});

test('validateCommand rejects extra keys', () => {
  const cmd = { request: { schemaVersion: 1, expectedRevision: 0, operation: { kind: 'saveWallet' } }, extra: 1 };
  assert.equal(validateCommand(cmd), false);
});
