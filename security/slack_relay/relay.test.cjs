'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {parseRequest,createLimiter,MAX_TEXT_LENGTH,MAX_PER_WINDOW,deliverMessage}=require('./relay');

test('relay only accepts its two channels and bounded nonempty text',()=>{
  for(const channel of ['feedback','crash'])assert.deepEqual(parseRequest({channel,text:'synthetic report'}),{channel,text:'synthetic report'});
  for(const input of [null,{channel:'other',text:'report'},{channel:'crash',text:' '},
    {channel:'feedback',text:'a'.repeat(MAX_TEXT_LENGTH+1)}])
    assert.throws(()=>parseRequest(input));
});
test('Slack failures and network exceptions never produce an acknowledgement',async()=>{
  const message={text:'synthetic'};
  await assert.rejects(()=>deliverMessage(message,'https://example.invalid',async()=>({ok:false})));
  await assert.rejects(()=>deliverMessage(message,'https://example.invalid',async()=>{throw new Error('network');}));
  let options;
  await deliverMessage(message,'https://example.invalid',async(url,value)=>{options=value;return {ok:true};});
  assert.equal(options.redirect,'error');assert.ok(options.signal);
  assert.deepEqual(JSON.parse(options.body),{text:'synthetic'});
});
test('App Check remains required at the callable boundary',()=>{
  const source=require('node:fs').readFileSync(require('node:path').join(__dirname,'index.js'),'utf8');
  assert.match(source,/enforceAppCheck:\s*true/);
});
test('instance limiter refuses floods and resets only at the window boundary',()=>{
  let now=0;const allow=createLimiter(()=>now);
  for(let index=0;index<MAX_PER_WINDOW;index++)assert.equal(allow(),true);
  assert.equal(allow(),false);
  now=59999;assert.equal(allow(),false);
  now=60000;assert.equal(allow(),true);
});
