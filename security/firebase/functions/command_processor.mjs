import {FieldValue} from 'firebase-admin/firestore';
import {collections,limits,identifier,validateCommand} from './command_validation.mjs';
import {applyCommand} from './command_policy.mjs';

export async function processMailbox(db,uid,operationId,{clock=Date.now}={}) {
  if(typeof uid!=='string'||uid.includes('/')||!identifier(operationId))throw new Error('Invalid mailbox path');
  const account=db.doc('users/'+uid);
  const commandRef=account.collection('financialCommands').doc(operationId);
  const stateRef=account.collection('financialState').doc('ledger');
  return db.runTransaction(async transaction=>{
    const command=await transaction.get(commandRef);
    if(!command.exists)return null;
    const data=command.data();
    if(data.result)return data.result; // Trigger redelivery never re-applies effects.
    const stateSnapshot=await transaction.get(stateRef);
    const state=stateSnapshot.data();
    const reject=code=>{
      const result={status:'rejected',code,revision:state?.revision??null};
      transaction.update(commandRef,{result,completedAt:FieldValue.serverTimestamp()});
      return result;
    };
    if(!validateCommand({request:data.request}))return reject('invalid-command');
    if(!stateSnapshot.exists||state?.status!=='active')return reject('migration-required');
    const ledger={};
    let records=0,bytes=0;
    for(const name of collections) {
      const snapshot=await transaction.get(account.collection(name).limit(limits.records+1));
      records+=snapshot.size;
      if(records>limits.records)return reject('ledger-too-large');
      ledger[name]=Object.fromEntries(snapshot.docs.map(doc=>[doc.id,doc.data()]));
      bytes+=Buffer.byteLength(JSON.stringify(ledger[name]));
      if(bytes>limits.ledgerBytes)return reject('ledger-too-large');
    }
    let rates;
    if(data.request.operation.kind==='setCurrency') {
      const snapshot=await transaction.get(db.doc('financialExchangeRates/'+state.currencyCode));
      rates=snapshot.data();
    }
    const outcome=applyCommand({request:data.request},ledger,state,{now:clock(),operationId,rates});
    if(outcome.result.status==='accepted') {
      for(const effect of outcome.effects) {
        const ref=account.collection(effect.collection).doc(effect.id);
        if(effect.data===null)transaction.delete(ref);else transaction.set(ref,effect.data);
      }
      transaction.set(stateRef,outcome.state);
    }
    transaction.update(commandRef,{result:outcome.result,completedAt:FieldValue.serverTimestamp()});
    return outcome.result;
  });
}
