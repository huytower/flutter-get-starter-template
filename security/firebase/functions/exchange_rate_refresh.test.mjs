import {test} from 'node:test';
import assert from 'node:assert/strict';
import {fetchRateTable} from './exchange_rate_refresh.mjs';
import {currencies} from './command_validation.mjs';

const now=Date.parse('2026-12-27T00:00:00Z');
const rows=currencies.filter(code=>code!=='USD').map(quote=>({base:'USD',quote,date:'2026-12-25',rate:quote==='VND'?25000:0.5}));
const fetcher=async()=>({ok:true,text:async()=>JSON.stringify(rows)});
test('trusted rate refresh validates complete quotes and records publish/fetch times',async()=>{
  const table=await fetchRateTable('USD',{fetcher,now});
  assert.deepEqual(table.rates.VND,{numerator:25000,denominator:1});
  assert.deepEqual(table.rates.EUR,{numerator:1,denominator:2});
  assert.equal(table.asOf,'2026-12-25T00:00:00Z');assert.equal(table.fetchedAt,new Date(now).toISOString());
});
test('missing, duplicate, invalid, stale and failed provider data are rejected',async()=>{
  for(const value of [rows.slice(1),[rows[0],...rows.slice(0,-1)],rows.map(row=>({...row,rate:-1})),
    rows.map(row=>({...row,date:'2026-11-01'}))])
    await assert.rejects(()=>fetchRateTable('USD',{now,fetcher:async()=>({ok:true,text:async()=>JSON.stringify(value)})}));
  await assert.rejects(()=>fetchRateTable('USD',{now,fetcher:async()=>({ok:false})}));
});
