'use strict';
const MAX_ATTEMPTS = 4;
function millis(value) {
  return value && typeof value.toMillis === 'function' ? value.toMillis() : NaN;
}
function canClaim(data, nowMs) {
  const attempts = data.attempts ?? 0;
  return data.status === 'pending' && millis(data.dueAt) <= nowMs &&
    (!data.leaseUntil || millis(data.leaseUntil) <= nowMs) &&
    Number.isInteger(attempts) && attempts >= 0 && attempts < MAX_ATTEMPTS;
}
function resultStatus(successes, retryable, attempts) {
  if (successes > 0) return 'sent';
  if (retryable && attempts < MAX_ATTEMPTS) return 'pending';
  return 'failed';
}
module.exports = { MAX_ATTEMPTS, canClaim, resultStatus };
