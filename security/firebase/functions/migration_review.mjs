import {collections,limits,requireThat,validateState,identifier,CommandRejection} from './command_validation.mjs';
import {validateRecord,active} from './ledger_records.mjs';
import {validateGroup} from './transaction_policy.mjs';

// Pure, offline review. This module neither initializes Admin SDK nor writes data.
export function reviewMigration(input) {
  try {
    requireThat(input?.evidence?.history==='never-reconciled'||input?.evidence?.history==='ever-reconciled','history-evidence-required');
    requireThat(typeof input.evidence.source==='string'&&input.evidence.source.trim().length>0,'history-evidence-required');
    const state=structuredClone(input.state),ledger=structuredClone(input.ledger);
    validateState(state);
    requireThat(state.revision===0,'initial-revision-required');
    requireThat(collections.every(name=>ledger[name]&&typeof ledger[name]==='object'&&!Array.isArray(ledger[name])),'invalid-ledger');
    requireThat(Object.values(ledger).reduce((sum,records)=>sum+Object.keys(records).length,0)<=limits.records,'ledger-too-large');
    requireThat(Buffer.byteLength(JSON.stringify(ledger))<=limits.ledgerBytes,'ledger-too-large');
    const hasHistory=Object.keys(ledger.reconciliations).length>0;
    requireThat(state.hasEverReconciled===(input.evidence.history==='ever-reconciled'),'currency-lock-evidence-mismatch');
    requireThat(!hasHistory||state.hasEverReconciled,'currency-lock-evidence-mismatch');
    // Historical reconciliations need a separately verified prior-cutoff chain.
    // Do not synthesize undo evidence from dates or collection ordering.
    requireThat(!hasHistory,'reconciliation-chain-review-required');
    for(const name of ['wallets','transactions','loans','budgets','categories'])for(const [id,value] of Object.entries(ledger[name])) {
      requireThat(identifier(id),'invalid-record-id');
      requireThat(active(value),'tombstone-review-required');
      validateRecord(name,{id,...value},state);
    }
    const visited=new Set();
    for(const [id,value] of Object.entries(ledger.transactions)) {
      if(visited.has(id))continue;
      const group=value.transferId?Object.entries(ledger.transactions).filter(([,item])=>item.transferId===value.transferId):[[id,value]];
      validateGroup(group.map(([key,record])=>({id:key,...record})),ledger);
      group.forEach(([key])=>visited.add(key));
    }
    requireThat(!state.lockedThrough&&!state.latestReconciliationId,'reconciliation-chain-review-required');
    return {status:'ready-for-staging-review',records:Object.fromEntries(collections.map(name=>[name,Object.keys(ledger[name]).length])),
      state,warning:'Dry-run only; evidence provenance and staged migration require independent review'};
  }catch(error) {
    if(!(error instanceof CommandRejection))throw error;
    return {status:'blocked',code:error.code};
  }
}
