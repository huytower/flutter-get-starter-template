import {test} from 'node:test';
import assert from 'node:assert/strict';
import {applyCommand} from './command_policy.mjs';
import {cycle} from './reconciliation_policy.mjs';
import {collections} from './command_validation.mjs';

const now=Date.parse('2026-12-27T10:00:00Z');
function fixture() {
  const ledger=Object.fromEntries(collections.map(name=>[name,{}]));
  ledger.wallets.cash={name:'Cash',balance:1000,type:'cash',createdAt:'2026-01-01T00:00:00Z',currencyCode:'USD'};
  ledger.wallets.bank={...ledger.wallets.cash,name:'Bank'};
  const state={protocol:1,status:'active',revision:0,currencyCode:'USD',auditDay:6,
    timeZone:'Asia/Ho_Chi_Minh',policyVersion:0,hasEverReconciled:false,lockedThrough:null,latestReconciliationId:null};
  return {ledger,state};
}
function run(operation,{ledger,state}=fixture(),options={}) {
  return applyCommand({request:{schemaVersion:1,expectedRevision:state.revision,operation}},
    ledger,state,{now,operationId:'operation',...options});
}
const transaction=(overrides={})=>({id:'transaction',type:'expense',amount:10,category:'Food',
  date:'2026-12-27T09:00:00Z',walletId:'cash',currencyCode:'USD',...overrides});
test('accepted write has effects and exactly one next revision, without mutating input',()=>{
  const source=fixture(),before=structuredClone(source);
  const result=run({kind:'saveTransactions',records:[transaction()]},source);
  assert.equal(result.result.status,'accepted');assert.equal(result.result.revision,1);
  assert.equal(result.effects[0].data.amount,10);assert.deepEqual(source,before);
});
test('closed period rejects both changed original date and new backdated records',()=>{
  const source=fixture();source.state.lockedThrough='2026-12-26T10:00:00Z';
  source.ledger.transactions.transaction=transaction({date:'2026-12-26T09:00:00Z'});delete source.ledger.transactions.transaction.id;
  assert.equal(run({kind:'saveTransactions',records:[transaction()]},source).result.code,'closed-period');
  assert.equal(run({kind:'saveTransactions',records:[transaction({id:'new',date:source.state.lockedThrough})]},source).result.code,'closed-period');
});
for(const age of [30*86400000,31*86400000-1,31*86400000])test('stored original edit age '+age,()=>{
  const source=fixture();source.ledger.transactions.transaction=transaction({date:new Date(now-age).toISOString()});delete source.ledger.transactions.transaction.id;
  assert.equal(run({kind:'saveTransactions',records:[transaction()]},source).result.status,age>=31*86400000?'rejected':'accepted');
});
test('incomplete, unequal and cross-wallet missing transfer fail',()=>{
  for(const records of [[transaction({type:'transfer_out',transferId:'pair'})],
    [transaction({type:'transfer_out',transferId:'pair'}),transaction({id:'in',type:'transfer_in',transferId:'pair',walletId:'bank',amount:11})]]) {
    assert.equal(run({kind:'saveTransactions',records}).result.status,'rejected');
  }
  assert.equal(run({kind:'saveTransactions',records:[transaction({type:'transfer_out',transferId:'pair'}),transaction({id:'in',type:'transfer_in',transferId:'pair',walletId:'bank'})]}).result.status,'accepted');
});
test('reconciliation derives book totals and durable first-close lock, undo restores prior cutoff',()=>{
  const source=fixture(),closed=run({kind:'reconcile',actualByWalletId:{cash:900}},source);
  assert.equal(closed.result.status,'accepted');assert.equal(closed.state.hasEverReconciled,true);
  for(const effect of closed.effects)source.ledger[effect.collection][effect.id]=effect.data;
  source.state=closed.state;
  const record=source.ledger.reconciliations.operation;
  assert.equal(record.systemTotal,2000);assert.equal(record.actualTotal,1900);
  assert.equal(run({kind:'reconcile',actualByWalletId:{}},source).result.code,'cycle-closed');
  const undone=run({kind:'undo',id:'operation'},source);
  assert.equal(undone.result.status,'accepted');assert.equal(undone.state.lockedThrough,null);
  assert.equal(undone.state.hasEverReconciled,true);
  assert.equal(run({kind:'setCurrency',currencyCode:'VND'},{...source,state:undone.state}).result.code,'currency-locked');
  assert.equal(run({kind:'undo',id:'operation'},source,{now:now+86400000}).result.code,'cycle-expired');
});
test('audit-day policy change retains cutoff and invalidates old cycle close',()=>{
  const source=fixture();source.state.lockedThrough='2026-12-25T00:00:00Z';
  const outcome=run({kind:'setAuditDay',auditDay:2},source);
  assert.equal(outcome.state.lockedThrough,source.state.lockedThrough);assert.equal(outcome.state.policyVersion,1);
});
test('calendar cycles use account timezone across midnight',()=>{
  const state={timeZone:'Asia/Ho_Chi_Minh',auditDay:6};
  assert.equal(cycle(Date.parse('2026-12-27T16:59:59Z'),state),'2026-12-27');
  assert.equal(cycle(Date.parse('2026-12-27T17:00:00Z'),state),'2027-01-03');
});
test('server rates only, stale rate rejected, rounding has nonzero floor',()=>{
  const source=fixture();
  assert.equal(run({kind:'setCurrency',currencyCode:'VND'},source).result.code,'rate-unavailable');
  const rates={base:'USD',asOf:new Date(now).toISOString(),rates:{VND:{numerator:25000,denominator:1}}};
  const outcome=run({kind:'setCurrency',currencyCode:'VND'},source,{rates});
  assert.equal(outcome.result.status,'accepted');assert.equal(outcome.effects.find(e=>e.collection==='wallets').data.balance,25000000);
  assert.equal(run({kind:'setCurrency',currencyCode:'VND'},source,{rates:{...rates,asOf:'2026-01-01T00:00:00Z'}}).result.code,'rate-unavailable');
});
test('loan and initial disbursement share one effect boundary; partial creation is rejected',()=>{
  const source=fixture();
  const record={id:'loan',direction:'borrow',principalAmount:100,walletId:'cash',
    createdAt:'2026-12-27T09:00:00Z',currencyCode:'USD'};
  assert.equal(run({kind:'saveLoan',record},source).result.code,'initial-loan-transaction-required');
  const initialTransaction=transaction({type:'debt_borrow',amount:100,liabilityId:'loan'});
  const outcome=run({kind:'saveLoan',record,initialTransaction},source);
  assert.equal(outcome.result.status,'accepted');
  assert.equal(outcome.effects.filter(effect=>['loans','transactions'].includes(effect.collection)).length,2);
  source.ledger.loans.loan={...record};
  source.ledger.transactions.transaction={...initialTransaction};
  assert.equal(run({kind:'saveTransactions',records:[transaction({id:'repay',type:'debt_repay',amount:101,liabilityId:'loan'})]},source).result.code,'invalid-loan-balance');
});
test('wallet deletion archives the wallet, removes both open transfer legs, preserves closed entries',()=>{
  const source=fixture();source.state.lockedThrough='2026-12-26T00:00:00Z';
  source.ledger.transactions.closed=transaction({id:'closed',date:'2026-12-25T00:00:00Z'});
  source.ledger.transactions.out=transaction({type:'transfer_out',transferId:'pair'});
  source.ledger.transactions.in=transaction({id:'in',type:'transfer_in',transferId:'pair',walletId:'bank'});
  const outcome=run({kind:'deleteWallet',id:'cash'},source);
  assert.equal(outcome.result.status,'accepted');
  assert.ok(outcome.effects.find(effect=>effect.collection==='wallets').data.archivedAt);
  assert.equal(outcome.effects.filter(effect=>effect.collection==='transactions').length,2);
  assert.equal(outcome.effects.some(effect=>effect.id==='closed'),false);
});
test('oversized cascade is rejected without any partial mutation',()=>{
  const source=fixture();
  for(let index=0;index<201;index++)source.ledger.transactions['entry'+index]=transaction({id:'entry'+index});
  const before=structuredClone(source);
  const outcome=run({kind:'deleteWallet',id:'cash'},source);
  assert.equal(outcome.result.code,'operation-too-large');assert.deepEqual(outcome.effects,[]);
  assert.deepEqual(source,before);
});
test('malformed nested records are terminal rejections rather than poisoned retries',()=>{
  for(const record of [null,[],1,'bad',{}])
    assert.equal(run({kind:'saveTransactions',records:[record]}).result.status,'rejected');
});
test('unknown fields, invalid date, foreign reference and entitlement injection fail',()=>{
  for(const record of [transaction({date:'2026-02-30T00:00:00Z'}),transaction({walletId:'foreign'}),transaction({amount:-1}),transaction({result:'accepted'})])
    assert.equal(run({kind:'saveTransactions',records:[record]}).result.status,'rejected');
  assert.equal(run({kind:'saveSettings',record:{hasPaidVip:true}}).result.status,'rejected');
});
