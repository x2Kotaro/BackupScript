// Shared rules for the PromptPay / bank-transfer top-up flow.
//
// A top-up row goes through these states:
//   pending  – QR is on screen, transfer window still open
//   expired  – QR window passed, but a late transfer is STILL credited (grace period)
//   stale    – past the grace period, no longer claimable
//   success  – matched with a bank notification and credited
//
// The satang part of the amount is the matching code, so a code must stay
// reserved for as long as its row can still be claimed. Reusing it earlier
// would credit a late transfer to the wrong user.

export const EXPIRE_MINUTES = 10;

// How long after the QR expires a transfer is still auto-credited to the
// original owner. Also the reservation window for the satang code.
export const GRACE_HOURS = 12;

// Max top-up rows one user may keep claimable at the same time. Stops a single
// user from reserving every satang code for a given amount.
export const MAX_ACTIVE_PER_USER = 3;

export function graceCutoff(now: Date = new Date()): Date {
  return new Date(now.getTime() - GRACE_HOURS * 60 * 60 * 1000);
}

/** Rows a bank notification is still allowed to settle. */
export function claimableWhere(now: Date = new Date()) {
  return {
    status: { in: ["pending", "expired"] },
    createdAt: { gt: graceCutoff(now) },
  };
}
