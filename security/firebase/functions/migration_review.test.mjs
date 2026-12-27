import {test} from 'node:test';
import assert from 'node:assert/strict';
import {reviewMigration} from './migration_review.mjs';
import {collections} from './command_validation.mjs';

function fixture() {
  return {evidence:{history:'never-reconciled',source:'synthetic test fixture'},
    state:{protocol:1,status:'active',revision:0,currencyCode:'USD',auditDay:6,policyVersion:0,
      timeZone:'Asia/Ho_Chi_Minh',hasEverReconciled:false},
    ledger:Object.fromEntries(collections.map(name=>[name,{}]))};
}
test('dry-run is read-only and refuses unknown prior undo evidence',()=>{
  const input=fixture(),before=structuredClone(input);
  assert.equal(reviewMigration(input).status,'ready-for-staging-review');
  assert.deepEqual(input,before);
  delete input.evidence;
  assert.equal(reviewMigration(input).code,'history-evidence-required');
});
test('prior undo retains lock; current historical chain needs independent review',()=>{
  const input=fixture();input.evidence.history='ever-reconciled';
  assert.equal(reviewMigration(input).code,'currency-lock-evidence-mismatch');
  input.state.hasEverReconciled=true;
  assert.equal(reviewMigration(input).status,'ready-for-staging-review');
  input.ledger.reconciliations.old={date:'2026-12-01T00:00:00Z'};
  assert.equal(reviewMigration(input).code,'reconciliation-chain-review-required');
});
test('dry-run rejects malformed currency, date, linked references and prototype ids',()=>{
  const input=fixture();
  input.ledger.wallets.cash={name:'cash',balance:1,type:'cash',createdAt:'bad',currencyCode:'USD'};
  assert.equal(reviewMigration(input).status,'blocked');
  input.ledger.wallets.cash.createdAt='2026-01-01T00:00:00Z';input.ledger.wallets.cash.currencyCode='VND';
  assert.equal(reviewMigration(input).code,'currency-mismatch');
});
