import {fields,requireThat,integer,identifier,timestamp} from './command_validation.mjs';
import {active,balance} from './ledger_records.mjs';

function calendarDay(time,timeZone) {
  const parts = new Intl.DateTimeFormat('en-CA',{timeZone,year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(time);
  const part = name => parts.find(item => item.type === name).value;
  return Date.UTC(Number(part('year')),Number(part('month'))-1,Number(part('day')));
}
export function cycle(time,state) {
  const day = calendarDay(time,state.timeZone);
  const weekday = (new Date(day).getUTCDay()+6)%7;
  const end = day + ((state.auditDay-weekday+7)%7)*86400000;
  return new Date(end).toISOString().slice(0,10);
}
function eligible(record,state,now) {
  return record != null && cycle(timestamp(record.date),state) === cycle(now,state) &&
    record.policyVersion === state.policyVersion;
}
export function reconcile(operation,ledger,state,now,operationId) {
  fields(operation,['kind','actualByWalletId'],['kind','actualByWalletId']);
  requireThat(operation.actualByWalletId && typeof operation.actualByWalletId === 'object' && !Array.isArray(operation.actualByWalletId));
  const previous = state.latestReconciliationId == null ? null : ledger.reconciliations[state.latestReconciliationId];
  requireThat(!eligible(previous,state,now),'cycle-closed');
  const wallets = Object.entries(ledger.wallets).filter(([,record])=>active(record)&&record.type!=='investment');
  requireThat(wallets.length>0,'wallet-missing');
  requireThat(Object.keys(operation.actualByWalletId).every(id=>wallets.some(([key])=>key===id)),'wallet-missing');
  const date = new Date(now).toISOString();
  requireThat(state.lockedThrough == null || now>timestamp(state.lockedThrough),'closed-period');
  const allocations = [], adjustmentTransactionIds = [];
  let systemTotal=0, actualTotal=0;
  for(const [id,record] of wallets) {
    const book = balance(ledger,id,now);
    const actual = operation.actualByWalletId[id] ?? book;
    requireThat(integer(actual,-9000000000000),'invalid-amount');
    allocations.push({walletId:id,walletName:record.name,bookBalance:book,actualBalance:actual});
    systemTotal += book; actualTotal += actual;
    const difference=actual-book;
    if(difference!==0) {
      const transactionId = operationId+'_'+adjustmentTransactionIds.length;
      requireThat(identifier(transactionId)&&!ledger.transactions[transactionId],'record-exists');
      ledger.transactions[transactionId]={type:difference>0?'income':'expense',amount:Math.abs(difference),
        category:'reconciliation',date,walletId:id,currencyCode:state.currencyCode,reconciliationId:operationId};
      adjustmentTransactionIds.push(transactionId);
    }
  }
  requireThat(Number.isSafeInteger(systemTotal)&&Number.isSafeInteger(actualTotal)&&Number.isSafeInteger(actualTotal-systemTotal),'amount-overflow');
  requireThat(!ledger.reconciliations[operationId],'record-exists');
  const day = new Date(calendarDay(now,state.timeZone));
  day.setUTCDate(day.getUTCDate()+4-(day.getUTCDay()||7));
  const year=day.getUTCFullYear();
  const week=Math.ceil(((day-Date.UTC(year,0,1))/86400000+1)/7);
  ledger.reconciliations[operationId]={year,week,systemTotal,actualTotal,difference:actualTotal-systemTotal,
    date,adjustmentTransactionIds,allocations,currencyCode:state.currencyCode,
    policyVersion:state.policyVersion,previousReconciliationId:state.latestReconciliationId??null,
    previousLockedThrough:state.lockedThrough??null};
  state.latestReconciliationId=operationId;state.lockedThrough=date;state.hasEverReconciled=true;
}
export function undo(operation,ledger,state,now) {
  fields(operation,['kind','id'],['kind','id']);
  requireThat(identifier(operation.id)&&state.latestReconciliationId===operation.id,'not-latest');
  const record=ledger.reconciliations[operation.id];
  requireThat(eligible(record,state,now),'cycle-expired');
  requireThat(Array.isArray(record.adjustmentTransactionIds)&&Object.hasOwn(record,'previousLockedThrough'),'migration-required');
  for(const id of record.adjustmentTransactionIds) {
    requireThat(ledger.transactions[id]?.reconciliationId===operation.id,'migration-required');
    delete ledger.transactions[id];
  }
  state.latestReconciliationId=record.previousReconciliationId;
  state.lockedThrough=record.previousLockedThrough;
  delete ledger.reconciliations[operation.id];
}
