import {fields,requireThat,identifier,integer,timestamp} from './command_validation.mjs';
import {active,validateRecord,wallet} from './ledger_records.mjs';

export function saveRecord(collection,operation,ledger,state) {
  fields(operation,collection==='loans'?['kind','record','initialTransaction']:['kind','record'],['kind','record']);
  const record=operation.record;
  validateRecord(collection,record,state);
  const original=ledger[collection][record.id];
  requireThat(!original||active(original),'immutable-record');
  if(collection==='wallets') {
    if(original) {
      for(const key of ['type','currencyCode','createdAt'])
        requireThat(original[key]===record[key],'immutable-wallet');
      if(state.lockedThrough!=null&&timestamp(original.createdAt)<=timestamp(state.lockedThrough))
        requireThat(original.balance===record.balance,'immutable-wallet');
    } else requireThat(state.lockedThrough==null||timestamp(record.createdAt)>timestamp(state.lockedThrough),'closed-period');
  }
  if(collection==='loans') {
    requireThat(wallet(ledger,record.walletId).type!=='investment','invalid-wallet');
    if(original) {
      const linked=Object.values(ledger.transactions).some(item=>item.liabilityId===record.id);
      if(linked) for(const key of ['principalAmount','direction','walletId','createdAt'])
        requireThat(original[key]===record[key],'immutable-loan');
    }
  }
  const {id,...data}=record;ledger[collection][id]=data;
}
export function deleteRecord(collection,operation,ledger,state,now) {
  fields(operation,['kind','id'],['kind','id']);
  const id=operation.id;
  requireThat(identifier(id)&&active(ledger[collection][id]),'record-missing');
  const references=Object.entries(ledger.transactions);
  const ids=new Set([id]);
  if(collection==='loans') {
    const target=ledger.loans[id];
    const normalize=value=>typeof value==='string'?value.trim().toLowerCase():'';
    for(const [key,record] of Object.entries(ledger.loans))
      if(active(record)&&record.direction===target.direction&&
        ((target.categoryId!=null&&record.categoryId===target.categoryId)||
          (normalize(target.categoryLabel)&&normalize(record.categoryLabel)===normalize(target.categoryLabel))))ids.add(key);
  }
  if(collection==='wallets'||collection==='loans') {
    const selected=references.filter(([,record])=>active(record)&&(collection==='wallets'
      ?record.walletId===id||record.investmentWalletId===id:ids.has(record.liabilityId)));
    const pairIds=new Set(selected.map(([,record])=>record.transferId).filter(Boolean));
    const targets=references.filter(([key,record])=>selected.some(([selectedId])=>selectedId===key)||pairIds.has(record.transferId));
    for(const [,record] of targets) {
      // Retain closed history. Wallet/loan tombstones preserve its references.
      if(state.lockedThrough!=null&&timestamp(record.date)<=timestamp(state.lockedThrough))continue;
      requireThat(record.reconciliationId==null,'immutable-record');
      record.deletedAt=new Date(now).toISOString();
    }
  }
  for(const key of ids) ledger[collection][key]={...ledger[collection][key],archivedAt:new Date(now).toISOString()};
}
export function saveSettings(operation,ledger,state) {
  fields(operation,['kind','record'],['kind','record']);
  const record=operation.record;
  fields(record,['birthYear','levelFeatureAnchorAt','hasVip','highestUserLevelReached',
    'hasViewedEmergencyFundEbook','hasCustomizedCategories','completedGuidelineTaskIds','currencySelectionSource']);
  if(record.birthYear!=null) requireThat(integer(record.birthYear,1900,2200));
  if(record.levelFeatureAnchorAt!=null) timestamp(record.levelFeatureAnchorAt);
  if(record.highestUserLevelReached!=null) requireThat(integer(record.highestUserLevelReached,1,3));
  for(const key of ['hasVip','hasViewedEmergencyFundEbook','hasCustomizedCategories'])
    if(record[key]!=null) requireThat(typeof record[key]==='boolean');
  if(record.completedGuidelineTaskIds!=null) requireThat(Array.isArray(record.completedGuidelineTaskIds)&&record.completedGuidelineTaskIds.every(item=>typeof item==='string'&&item.length<=160));
  if(record.currencySelectionSource!=null) requireThat(['detected','user_selected','migrated'].includes(record.currencySelectionSource));
  ledger.profile.settings={...ledger.profile.settings,...record,currencyCode:state.currencyCode,weeklyAuditDayIndex:state.auditDay};
}
export function setAuditDay(operation,ledger,state,now) {
  fields(operation,['kind','auditDay'],['kind','auditDay']);
  requireThat(integer(operation.auditDay,0,6));
  requireThat(operation.auditDay!==state.auditDay,'unchanged-policy');
  state.auditDay=operation.auditDay;state.policyVersion++;
  ledger.profile.settings={...ledger.profile.settings,weeklyAuditDayIndex:state.auditDay,weeklyAuditDayChangedAt:new Date(now).toISOString()};
}
