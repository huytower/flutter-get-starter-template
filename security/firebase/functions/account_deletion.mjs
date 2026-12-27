import {onCall,HttpsError} from 'firebase-functions/v2/https';
import {FieldValue} from 'firebase-admin/firestore';

export function requireRecentAuthentication(request,now=Date.now()) {
  if(!request.auth)throw new HttpsError('unauthenticated','Sign in required');
  const authenticatedAt=request.auth.token?.auth_time;
  if(!Number.isInteger(authenticatedAt)||now/1000-authenticatedAt>240||authenticatedAt>now/1000+30)
    throw new HttpsError('failed-precondition','Recent sign-in required');
  if(request.data==null||Object.keys(request.data).length!==1||request.data.expectedUid!==request.auth.uid)
    throw new HttpsError('invalid-argument','Account changed');
  return request.auth.uid;
}
export async function deleteFinancialAccountData(db,uid) {
  const account=db.doc('users/'+uid),state=account.collection('financialState').doc('ledger');
  // Durable fence survives partial recursive deletion. An account-deleted UID
  // cannot resume financial writes if native Auth deletion subsequently fails.
  await db.runTransaction(async transaction=>{
    await transaction.get(state);
    transaction.set(state,{status:'deleting',deletionRequestedAt:FieldValue.serverTimestamp()});
  });
  for(const collection of await account.listCollections()) {
    if(collection.id==='financialState')continue;
    await db.recursiveDelete(collection);
  }
  // Keep only the nonfinancial deletion fence, permitting an authenticated retry.
  await account.delete();
  const remaining=await account.listCollections();
  if(remaining.some(collection=>collection.id!=='financialState'))
    throw new Error('Account deletion verification failed');
  return {status:'deleted'};
}
export async function completeDeletedAccount(db,uid) {
  const state=await db.doc('users/'+uid+'/financialState/ledger').get();
  if(state.data()?.status==='deleting') await db.recursiveDelete(db.doc('users/'+uid));
}
export function accountDeletionFunction(db) {
  return onCall({region:'asia-southeast1',enforceAppCheck:true},request=>
    deleteFinancialAccountData(db,requireRecentAuthentication(request)));
}
