import { after, before, test } from 'node:test';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, setDoc } from 'firebase/firestore';

let env;
before(async () => {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8185') throw Error('Local Firestore emulator required');
  env = await initializeTestEnvironment({projectId: 'demo-mobile-ownership'});
});
after(async () => env?.cleanup());
test('only the owner can sync each ledger collection and erase their account records', async () => {
  const owner = env.authenticatedContext('alice').firestore();
  const other = env.authenticatedContext('bob').firestore();
  const guest = env.unauthenticatedContext().firestore();
  for (const name of ['wallets','transactions','budgets','reconciliations','categories','loans','profile']) {
    const path = 'users/alice/' + name;
    const id = name === 'profile' ? 'settings' : 'record';
    const record = doc(owner, path, id);
    await assertSucceeds(setDoc(record, {localId:id}));
    await assertSucceeds(getDocs(collection(owner, path)));
    for (const db of [other, guest]) {
      const forbidden = doc(db,path,id);
      await assertFails(getDocs(collection(db, path)));
      await assertFails(getDoc(forbidden));
      await assertFails(setDoc(forbidden,{localId:id}));
      await assertFails(deleteDoc(forbidden));
    }
    await assertSucceeds(deleteDoc(record));
  }
  await assertFails(setDoc(doc(owner,'users/alice/profile/settings'),{hasPaidVip:true}));
  await assertFails(setDoc(doc(owner,'users/alice/profile/extra'),{currency:'USD'}));
  await assertFails(setDoc(doc(owner,'users/alice/unknown/example'),{}));
});

test('legacy account and deletion records remain owner-only', async () => {
  const owner = env.authenticatedContext('alice').firestore();
  const other = env.authenticatedContext('bob').firestore();
  const guest = env.unauthenticatedContext().firestore();
  for (const path of ['users/alice','users/alice/deletions/record']) {
    await assertSucceeds(setDoc(doc(owner,path), {status:'pending'}));
    await assertSucceeds(getDoc(doc(owner,path)));
    for (const db of [other, guest]) {
      await assertFails(getDoc(doc(db,path)));
      await assertFails(setDoc(doc(db,path), {status:'changed'}));
      await assertFails(deleteDoc(doc(db,path)));
    }
    await assertSucceeds(deleteDoc(doc(owner,path)));
  }
});

test('legacy settings can sync while the paid field remains read-only', async () => {
  const path = 'users/legacy/profile/settings';
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(doc(ctx.firestore(), path), {currency:'USD', hasPaidVip:true});
  });
  const ref = doc(env.authenticatedContext('legacy').firestore(), path);
  await assertSucceeds(setDoc(ref, {currency:'VND',hasVip:false}, {merge:true}));
  await assertFails(setDoc(ref, {hasPaidVip:false}, {merge:true}));
  await assertFails(setDoc(ref, {currency:'USD'}));
  await assertSucceeds(deleteDoc(ref));
});
