import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { logger } from 'firebase-functions';

initializeApp();
const db = getFirestore();

const ALLOWED_OPERATIONS = new Set([
  'saveWallet', 'deleteWallet', 'saveTransactions', 'deleteTransactions',
  'saveLoan', 'deleteLoan', 'reconcile', 'undo', 'setAuditDay', 'setCurrency',
  'saveSettings', 'saveCategory', 'deleteCategory', 'saveBudget', 'deleteBudget',
]);

function isMigrated(uid) {
  return db.doc(`users/${uid}/financialState/ledger`).get().then((s) => s.exists);
}

export function validateCommand(data) {
  if (!data || typeof data !== 'object') return false;
  if (!data.request || typeof data.request !== 'object') return false;
  const r = data.request;
  if (r.schemaVersion !== 1) return false;
  if (!Number.isInteger(r.expectedRevision) || r.expectedRevision < 0) return false;
  if (!r.operation || typeof r.operation !== 'object') return false;
  if (!ALLOWED_OPERATIONS.has(r.operation.kind)) return false;
  if (Object.keys(data).length !== 1) return false;
  if (Object.keys(r).length !== 3) return false;
  return true;
}

export const processFinancialCommand = onCall(
  { enforceAppCheck: true, region: 'asia-southeast1' },
  async (request) => {
    if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in required');
    const uid = request.auth.uid;
    const { operationId, command } = request.data || {};
    if (typeof operationId !== 'string' || !operationId) {
      throw new HttpsError('invalid-argument', 'operationId required');
    }
    if (!validateCommand(command)) {
      throw new HttpsError('invalid-argument', 'Invalid command');
    }
    const migrated = await isMigrated(uid);
    if (!migrated) {
      throw new HttpsError('failed-precondition', 'Account not migrated');
    }
    const ref = db.doc(`users/${uid}/financialCommands/${operationId}`);
    const snap = await ref.get();
    if (snap.exists) {
      return { status: 'duplicate', result: snap.data().result || null };
    }
    await ref.set({
      request: command.request,
      createdAt: FieldValue.serverTimestamp(),
    });
    // Closed-period enforcement placeholder: extend per operation kind.
    await ref.update({
      result: { ok: true },
      completedAt: FieldValue.serverTimestamp(),
    });
    logger.info('financial command processed', { uid, operationId, kind: command.request.operation.kind });
    return { status: 'ok', result: { ok: true } };
  },
);
