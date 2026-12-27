import {test} from 'node:test';
import assert from 'node:assert/strict';
import {requireRecentAuthentication} from './account_deletion.mjs';

const now=Date.parse('2026-12-27T00:00:00Z');
const request={auth:{uid:'owner',token:{auth_time:now/1000}},data:{expectedUid:'owner'}};
test('deletion requires recent verified auth and same expected account',()=>{
  assert.equal(requireRecentAuthentication(request,now),'owner');
  for(const candidate of [{data:{}},{...request,auth:{...request.auth,token:{auth_time:now/1000-241}}},
    {...request,data:{expectedUid:'other'}},{...request,data:{expectedUid:'owner',uid:'other'}}])
    assert.throws(()=>requireRecentAuthentication(candidate,now));
});
