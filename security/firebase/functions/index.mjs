import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {refreshRateTables} from './exchange_rate_refresh.mjs';
import {onDocumentCreated} from 'firebase-functions/v2/firestore';
import {auth} from 'firebase-functions/v1';
import {accountDeletionFunction,completeDeletedAccount} from './account_deletion.mjs';
import {processMailbox} from './command_processor.mjs';

initializeApp();
const db=getFirestore();
export const deleteFinancialAccountData=accountDeletionFunction(db);
export const completeAccountDeletion=auth.user().onDelete(user=>completeDeletedAccount(db,user.uid));
export const refreshFinancialExchangeRates=onSchedule({schedule:'every 12 hours',region:'asia-southeast1'},()=>refreshRateTables(db));
export {validateCommand} from './command_validation.mjs';
export const processFinancialCommand=onDocumentCreated({
  document:'users/{uid}/financialCommands/{operationId}',
  region:'asia-southeast1',
  retry:true,
},event=>processMailbox(db,event.params.uid,event.params.operationId));
