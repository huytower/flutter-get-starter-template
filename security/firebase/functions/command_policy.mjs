import {CommandRejection,requireThat,validateCommand,validateState,limits,collections} from './command_validation.mjs';
import {saveTransactions,deleteTransactions} from './transaction_policy.mjs';
import {saveRecord,deleteRecord,saveSettings,setAuditDay} from './records_policy.mjs';
import {reconcile,undo} from './reconciliation_policy.mjs';
import {setCurrency} from './currency_policy.mjs';

export function applyCommand(command,source,stateSource,{now,operationId,rates}={}) {
  try {
    requireThat(validateCommand(command),'invalid-command');
    validateState(stateSource);
    requireThat(command.request.expectedRevision===stateSource.revision,'revision-conflict');
    requireThat(Number.isFinite(now),'invalid-server-time');
    const ledger=structuredClone(source),state=structuredClone(stateSource);
    const operation=command.request.operation;
    switch(operation.kind) {
      case 'saveTransactions':saveTransactions(operation,ledger,state,now);break;
      case 'deleteTransactions':deleteTransactions(operation,ledger,state,now);break;
      case 'reconcile':reconcile(operation,ledger,state,now,operationId);break;
      case 'undo':undo(operation,ledger,state,now);break;
      case 'setAuditDay':setAuditDay(operation,ledger,state,now);break;
      case 'setCurrency':setCurrency(operation,ledger,state,now,rates);break;
      case 'saveSettings':saveSettings(operation,ledger,state);break;
      default: {
        const match=/^(save|delete)(Wallet|Loan|Category|Budget)$/.exec(operation.kind);
        requireThat(match);
        const collection={Wallet:'wallets',Loan:'loans',Category:'categories',Budget:'budgets'}[match[2]];
        if(match[1]==='save') {
          if(collection==='loans'&&!source.loans[operation.record?.id]) {
            requireThat(operation.initialTransaction?.liabilityId===operation.record.id&&
              operation.initialTransaction.amount===operation.record.principalAmount&&
              operation.initialTransaction.walletId===operation.record.walletId&&
              operation.initialTransaction.type===(operation.record.direction==='borrow'?'debt_borrow':'debt_lend'),'initial-loan-transaction-required');
          }
          saveRecord(collection,operation,ledger,state);
          if(collection==='loans'&&operation.initialTransaction)
            saveTransactions({kind:'saveTransactions',records:[operation.initialTransaction]},ledger,state,now);
        }
        else deleteRecord(collection,operation,ledger,state,now);
      }
    }
    const effects=[];
    for(const collection of collections) for(const id of new Set([...Object.keys(source[collection]),...Object.keys(ledger[collection])])) {
      if(JSON.stringify(source[collection][id])!==JSON.stringify(ledger[collection][id]))
        effects.push({collection,id,data:ledger[collection][id]??null});
    }
    requireThat(effects.length<=limits.writes&&Buffer.byteLength(JSON.stringify(effects))<=limits.effectBytes,'operation-too-large');
    requireThat(Buffer.byteLength(JSON.stringify(ledger))<=limits.ledgerBytes,'ledger-too-large');
    state.revision++;
    return {result:{status:'accepted',revision:state.revision},state,effects};
  } catch(error) {
    if(!(error instanceof CommandRejection))throw error;
    return {result:{status:'rejected',code:error.code,revision:stateSource?.revision??null},effects:[]};
  }
}
