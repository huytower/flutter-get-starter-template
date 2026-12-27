import {test,before,after} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {doc,setDoc,getDoc,updateDoc,deleteDoc} from 'firebase/firestore';
import {initializeApp,deleteApp} from 'firebase-admin/app';
import {getAuth} from 'firebase-admin/auth';
import {getFirestore} from 'firebase-admin/firestore';
import {deleteFinancialAccountData,completeDeletedAccount} from './functions/account_deletion.mjs';
import {processMailbox} from './functions/command_processor.mjs';

const projectId='demo-mobile-ownership';
let environment,app,admin;
const state={protocol:1,status:'active',revision:0,currencyCode:'USD',auditDay:6,policyVersion:0,
  timeZone:'Asia/Ho_Chi_Minh',hasEverReconciled:false,lockedThrough:null,latestReconciliationId:null};
const wallet={id:'cash',name:'Cash',balance:100,type:'cash',createdAt:'2026-01-01T00:00:00Z',currencyCode:'USD'};
const command=(operation,expectedRevision=0)=>({request:{schemaVersion:1,expectedRevision,operation}});
before(async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST,'Requires local emulator');
  environment=await initializeTestEnvironment({projectId,firestore:{rules:await readFile(new URL('./firestore.rules',import.meta.url),'utf8')}});
  app=initializeApp({projectId},'mailbox-tests');admin=getFirestore(app);
});
after(async()=>{await environment?.cleanup();if(app)await deleteApp(app);});
async function seed(uid) {
  await admin.doc('users/'+uid+'/financialState/ledger').set(state);
  return environment.authenticatedContext(uid).firestore();
}
async function result(uid,id) {
  const reference=admin.doc('users/'+uid+'/financialCommands/'+id);
  for(let attempt=0;attempt<100;attempt++) {
    const data=(await reference.get()).data();
    if(data?.result)return data.result;
    await new Promise(resolve=>setTimeout(resolve,100));
  }
  assert.fail('Actual Functions trigger did not finish');
}
test('Rules deny foreign UID, direct writes, fabricated state/result and immutable command changes',async()=>{
  const client=await seed('owner');
  const foreign=environment.authenticatedContext('other').firestore();
  await assertFails(setDoc(doc(foreign,'users/owner/financialCommands/foreign'),command({kind:'saveWallet',record:wallet})));
  await assertFails(getDoc(doc(foreign,'users/owner/financialState/ledger')));
  await assertFails(setDoc(doc(client,'users/owner/wallets/cash'),wallet));
  await assertFails(updateDoc(doc(client,'users/owner/financialState/ledger'),{revision:9}));
  const reference=doc(client,'users/owner/financialCommands/original');
  await assertSucceeds(setDoc(reference,command({kind:'saveWallet',record:wallet})));
  await assertFails(updateDoc(reference,{request:command({kind:'deleteWallet',id:'cash'}).request}));
  await assertFails(updateDoc(reference,{result:{status:'accepted'}}));
  await assertFails(deleteDoc(reference));
  await assertFails(setDoc(doc(client,'users/owner/financialCommands/forged'),{...command({kind:'saveWallet',record:wallet}),result:{status:'accepted'}}));
  assert.equal((await result('owner','original')).status,'accepted');
});
test('actual trigger applies effects once; redelivery and revision conflict have no second effect',async()=>{
  const client=await seed('trigger');
  await setDoc(doc(client,'users/trigger/financialCommands/save'),command({kind:'saveWallet',record:wallet}));
  assert.deepEqual(await result('trigger','save'),{status:'accepted',revision:1});
  assert.equal((await admin.doc('users/trigger/wallets/cash').get()).data().balance,100);
  assert.deepEqual(await processMailbox(admin,'trigger','save'),{status:'accepted',revision:1});
  assert.equal((await admin.doc('users/trigger/financialState/ledger').get()).data().revision,1);
  await setDoc(doc(client,'users/trigger/financialCommands/conflict'),command({kind:'saveWallet',record:{...wallet,id:'bank'}}));
  assert.equal((await result('trigger','conflict')).code,'revision-conflict');
  assert.equal((await admin.doc('users/trigger/wallets/bank').get()).exists,false);
});
test('two concurrent commands at same revision accept exactly one',async()=>{
  const client=await seed('concurrent');
  await Promise.all(['first','second'].map(id=>setDoc(doc(client,'users/concurrent/financialCommands/'+id),command({kind:'saveWallet',record:{...wallet,id}}))));
  const results=await Promise.all(['first','second'].map(id=>result('concurrent',id)));
  assert.equal(results.filter(value=>value.status==='accepted').length,1);
  assert.equal(results.filter(value=>value.code==='revision-conflict').length,1);
});
test('close versus edit and double undo share the revision fence through actual triggers',async()=>{
  const client=await seed('close-race');
  const {id,...stored}=wallet;
  await admin.doc('users/close-race/wallets/cash').set(stored);
  const record={id:'entry',type:'expense',amount:10,category:'Food',walletId:'cash',currencyCode:'USD',
    date:new Date(Date.now()-1000).toISOString()};
  const {id:transactionId,...transaction}=record;
  await admin.doc('users/close-race/transactions/entry').set(transaction);
  await Promise.all([
    setDoc(doc(client,'users/close-race/financialCommands/close'),command({kind:'reconcile',actualByWalletId:{}})),
    setDoc(doc(client,'users/close-race/financialCommands/edit'),command({kind:'saveTransactions',records:[{...record,amount:11}]})),
  ]);
  const pair=await Promise.all(['close','edit'].map(id=>result('close-race',id)));
  assert.equal(pair.filter(item=>item.status==='accepted').length,1);
  assert.equal(pair.filter(item=>item.code==='revision-conflict').length,1);
  let revision=1,reconciliationId='close';
  if(pair[0].status!=='accepted') {
    reconciliationId='second-close';
    await setDoc(doc(client,'users/close-race/financialCommands/'+reconciliationId),command({kind:'reconcile',actualByWalletId:{}},revision));
    assert.equal((await result('close-race',reconciliationId)).status,'accepted');revision++;
  }
  await setDoc(doc(client,'users/close-race/financialCommands/closed-edit'),command({kind:'saveTransactions',records:[{...record,amount:12}]},revision));
  assert.equal((await result('close-race','closed-edit')).code,'closed-period');
  await Promise.all(['undo-first','undo-second'].map(id=>setDoc(doc(client,'users/close-race/financialCommands/'+id),command({kind:'undo',id:reconciliationId},revision))));
  const undo=await Promise.all(['undo-first','undo-second'].map(id=>result('close-race',id)));
  assert.equal(undo.filter(item=>item.status==='accepted').length,1);
  assert.equal(undo.filter(item=>item.code==='revision-conflict').length,1);
  const finalState=(await admin.doc('users/close-race/financialState/ledger').get()).data();
  assert.equal(finalState.hasEverReconciled,true);assert.equal(finalState.lockedThrough,null);
});
test('account deletion fences commands, deletes closed history, and permits interrupted retry',async()=>{
  const client=await seed('deletion');
  await admin.doc('users/deletion/transactions/closed').set({amount:999});
  await admin.doc('users/deletion/profile/settings').set({hasPaidVip:true});
  await admin.doc('users/deletion').set({name:'synthetic'});
  assert.deepEqual(await deleteFinancialAccountData(admin,'deletion'),{status:'deleted'});
  assert.equal((await admin.collection('users/deletion/transactions').get()).size,0);
  assert.equal((await admin.collection('users/deletion/profile').get()).size,0);
  assert.equal((await admin.doc('users/deletion').get()).exists,false);
  const fence=(await admin.doc('users/deletion/financialState/ledger').get()).data();
  assert.deepEqual(Object.keys(fence).sort(),['deletionRequestedAt','status']);
  await assertFails(setDoc(doc(client,'users/deletion/financialCommands/late'),command({kind:'saveWallet',record:wallet})));
  assert.deepEqual(await deleteFinancialAccountData(admin,'deletion'),{status:'deleted'});
  if(process.env.FIREBASE_AUTH_EMULATOR_HOST) {
    await getAuth(app).createUser({uid:'deletion'});
    await getAuth(app).deleteUser('deletion');
    for(let attempt=0;attempt<100;attempt++) {
      if(!(await admin.doc('users/deletion/financialState/ledger').get()).exists)break;
      await new Promise(resolve=>setTimeout(resolve,100));
    }
  } else await completeDeletedAccount(admin,'deletion');
  assert.equal((await admin.doc('users/deletion/financialState/ledger').get()).exists,false);
});
test('legacy writes remain supported, nonmigrated mailbox and entitlement elevation fail',async()=>{
  const client=environment.authenticatedContext('legacy').firestore();
  await assertSucceeds(setDoc(doc(client,'users/legacy/wallets/cash'),wallet));
  await assertFails(setDoc(doc(client,'users/legacy/financialCommands/command'),command({kind:'saveWallet',record:wallet})));
  await assertFails(setDoc(doc(client,'users/legacy/profile/settings'),{hasPaidVip:true}));
});
