import {currencies,integer,requireThat,timestamp} from './command_validation.mjs';

export async function fetchRateTable(base,{fetcher=fetch,now=Date.now()}={}) {
  requireThat(currencies.includes(base),'invalid-currency');
  const quotes=currencies.filter(currency=>currency!==base);
  const response=await fetcher('https://api.frankfurter.dev/v2/rates?base='+base+'&quotes='+quotes.join(','),
    {redirect:'error',signal:AbortSignal.timeout(10000)});
  requireThat(response.ok,'rate-unavailable');
  const text=await response.text();
  requireThat(Buffer.byteLength(text)<=65536,'rate-unavailable');
  const rows=JSON.parse(text);
  requireThat(Array.isArray(rows)&&rows.length===quotes.length,'rate-unavailable');
  const dates=new Set(),rates={};
  for(const row of rows) {
    requireThat(row.base===base&&quotes.includes(row.quote)&&!rates[row.quote]&&
      typeof row.rate==='number'&&Number.isFinite(row.rate)&&row.rate>0,'rate-unavailable');
    requireThat(typeof row.date==='string'&&/^\d{4}-\d\d-\d\d$/.test(row.date),'rate-unavailable');
    timestamp(row.date+'T00:00:00Z');dates.add(row.date);
    const match=/^(\d+)(?:\.(\d+))?(?:e([+-]?\d+))?$/.exec(row.rate.toString());
    requireThat(match,'rate-unavailable');
    const decimals=match[2]??'',exponent=Number(match[3]??0)-decimals.length;
    const numerator=BigInt(match[1]+decimals)*10n**BigInt(Math.max(0,exponent));
    const denominator=10n**BigInt(Math.max(0,-exponent));
    let first=numerator,second=denominator;
    while(second!==0n)[first,second]=[second,first%second];
    rates[row.quote]={numerator:Number(numerator/first),denominator:Number(denominator/first)};
    requireThat(integer(rates[row.quote].numerator,1)&&integer(rates[row.quote].denominator,1),'rate-unavailable');
  }
  requireThat(dates.size===1,'rate-unavailable');
  const asOf=[...dates][0]+'T00:00:00Z';
  requireThat(now-timestamp(asOf)>=0&&now-timestamp(asOf)<=7*86400000,'rate-unavailable');
  return {base,rates,asOf,fetchedAt:new Date(now).toISOString(),provider:'frankfurter-v2'};
}
export async function refreshRateTables(db,options) {
  const tables=await Promise.all(currencies.map(base=>fetchRateTable(base,options)));
  const batch=db.batch();
  for(const table of tables)batch.set(db.doc('financialExchangeRates/'+table.base),table);
  await batch.commit();
}
