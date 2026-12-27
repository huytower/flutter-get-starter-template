export class CommandRejection extends Error {
  constructor(code) { super(code); this.code = code; }
}
export function requireThat(condition, code = 'invalid-command') {
  if (!condition) throw new CommandRejection(code);
}
export const collections = ['wallets','transactions','loans','reconciliations','categories','budgets','profile'];
export const limits = Object.freeze({requestBytes: 65536, ledgerBytes: 4 * 1024 * 1024, records: 5000, writes: 200, effectBytes: 512 * 1024});
export const currencies = ['VND','USD','JPY','EUR','KRW','CNY'];
export const object = value => value !== null && typeof value === 'object' && !Array.isArray(value) && Object.getPrototypeOf(value) === Object.prototype;
export const identifier = value => typeof value === 'string' && /^[A-Za-z0-9_-]{1,160}$/.test(value) && !['__proto__','constructor','prototype'].includes(value);
export const integer = (value, min = 0, max = 9000000000000) => Number.isSafeInteger(value) && value >= min && value <= max;
export function fields(value, allowed, required = []) {
  requireThat(object(value) && Object.keys(value).every(key => allowed.includes(key)) && required.every(key => Object.hasOwn(value, key)));
}
export function timestamp(value) {
  requireThat(typeof value === 'string' && /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,6})?Z$/.test(value), 'invalid-date');
  const result = Date.parse(value);
  requireThat(Number.isFinite(result) && new Date(result).toISOString().slice(0,19) === value.slice(0,19), 'invalid-date');
  return result;
}
export function boundedJson(value, depth = 0) {
  requireThat(depth <= 8);
  if (value === null || typeof value === 'boolean') return;
  if (typeof value === 'number') { requireThat(Number.isFinite(value)); return; }
  if (typeof value === 'string') { requireThat(value.length <= 4000); return; }
  if (Array.isArray(value)) {
    requireThat(value.length <= 256);
    value.forEach(item => boundedJson(item, depth + 1)); return;
  }
  requireThat(object(value) && Object.keys(value).length <= 128);
  for (const [key, item] of Object.entries(value)) {
    requireThat(key.length <= 160 && !['__proto__','constructor','prototype'].includes(key));
    boundedJson(item, depth + 1);
  }
}
export const operationKinds = ['saveWallet','deleteWallet','saveTransactions','deleteTransactions','saveLoan','deleteLoan','reconcile','undo','setAuditDay','setCurrency','saveSettings','saveCategory','deleteCategory','saveBudget','deleteBudget'];
export function validateCommand(data) {
  try {
    fields(data, ['request'], ['request']);
    fields(data.request, ['schemaVersion','expectedRevision','operation'], ['schemaVersion','expectedRevision','operation']);
    requireThat(data.request.schemaVersion === 1 && integer(data.request.expectedRevision));
    requireThat(object(data.request.operation) && operationKinds.includes(data.request.operation.kind));
    requireThat(Buffer.byteLength(JSON.stringify(data)) <= limits.requestBytes);
    boundedJson(data);
    return true;
  } catch (error) {
    if (error instanceof CommandRejection) return false;
    throw error;
  }
}
export function validateState(state) {
  requireThat(object(state) && state.protocol === 1 && state.status === 'active' && integer(state.revision), 'migration-required');
  requireThat(currencies.includes(state.currencyCode) && integer(state.auditDay,0,6) && integer(state.policyVersion), 'migration-required');
  requireThat(typeof state.hasEverReconciled === 'boolean' && typeof state.timeZone === 'string', 'migration-required');
  try { new Intl.DateTimeFormat('en', {timeZone: state.timeZone}).format(); } catch { throw new CommandRejection('migration-required'); }
  if (state.lockedThrough != null) timestamp(state.lockedThrough);
  if (state.latestReconciliationId != null) requireThat(identifier(state.latestReconciliationId), 'migration-required');
}
