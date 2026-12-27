import {balance,incoming,active} from './ledger_records.mjs';
import {fields,requireThat,currencies,integer,timestamp} from './command_validation.mjs';

// Rates are server-maintained documents; clients cannot supply a rate.
export function setCurrency(operation,ledger,state,now,rates) {
  fields(operation,['kind','currencyCode'],['kind','currencyCode']);
  requireThat(!state.hasEverReconciled&&!state.lockedThrough&&!Object.keys(ledger.reconciliations).length,'currency-locked');
  const target=operation.currencyCode;
  requireThat(currencies.includes(target)&&target!==state.currencyCode,'invalid-currency');
  requireThat(rates?.base===state.currencyCode&&integer(rates.rates?.[target]?.numerator,1)&&integer(rates.rates[target].denominator,1),'rate-unavailable');
  const age=now-timestamp(rates.fetchedAt??rates.asOf);
  const publicationAge=now-timestamp(rates.asOf);
  requireThat(age>=0&&age<86400000&&publicationAge>=0&&publicationAge<=7*86400000,'rate-unavailable');
  const {numerator,denominator}=rates.rates[target];
  const convert=value=>{
    requireThat(Number.isSafeInteger(value),'invalid-amount');
    const absolute=BigInt(Math.abs(value))*BigInt(numerator);
    const rounded=(absolute*2n+BigInt(denominator))/(2n*BigInt(denominator));
    const nonzero=value===0?0n:(rounded===0n?1n:rounded);
    const result=Number(nonzero)*(value<0?-1:1);
    requireThat(integer(result,-9000000000000),'amount-overflow');return result;
  };
  const displayed=Object.fromEntries(Object.entries(ledger.wallets).filter(([,record])=>active(record)).map(([id])=>[id,convert(balance(ledger,id))]));
  for(const [collection,keys] of [['wallets',['balance']],['transactions',['amount']],['loans',['principalAmount']],['budgets',['limit']]]) {
    for(const record of Object.values(ledger[collection])) {
      requireThat(record.currencyCode===state.currencyCode,'currency-mismatch');
      for(const key of keys) record[key]=convert(record[key]);
      if(collection==='loans'&&record.installments) for(const installment of record.installments) installment.amount=convert(installment.amount);
      record.currencyCode=target;
    }
  }
  for(const [id,total] of Object.entries(displayed)) {
    const moves=Object.values(ledger.transactions).filter(record=>active(record)&&record.walletId===id).reduce((sum,record)=>sum+(incoming.has(record.type)?record.amount:-record.amount),0);
    requireThat(Number.isSafeInteger(moves)&&integer(total-moves,-9000000000000),'amount-overflow');
    ledger.wallets[id].balance=total-moves;
  }
  state.currencyCode=target;
  ledger.profile.settings={...ledger.profile.settings,currencyCode:target,currencySelectionSource:'user_selected'};
}
