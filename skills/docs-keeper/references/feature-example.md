# Password reset

> A finished feature doc, written from [../templates/feature.md](../templates/feature.md), to show the level of detail an agent needs. Not copied into projects; its paths and links are illustrative.

**Related:** [password-reset](../../openspec/specs/password-reset/spec.md), [tech/backend](../tech/backend.md), [tech/email](../tech/email.md)

Lets a signed-out user regain access through an emailed link. Covers email-and-password accounts only; SSO accounts reset in their identity provider.

## Entry points

| Trigger | Who / gate | Input |
| --- | --- | --- |
| `POST /auth/reset-request` from the "Forgot password" page | Anyone; rate-limited per IP and per email | email |
| `POST /auth/reset-confirm` from the emailed link | Holder of a valid token | token, new password |

## How it works

### Request a reset

1. `requestReset` normalises the email and loads the user. For an unknown or SSO-only email it stops here, returning the same response as for a match.
2. `createResetToken` deletes the user's older tokens and stores a hash of a new random token, with its expiry, in `password_reset_tokens`.
3. `requestReset` enqueues a `SendResetEmail` job; `sendResetEmail` renders the `password-reset` template with the raw token in the link.

**Outcome:** always `202` with the same message. For a matching user a `SendResetEmail` job is queued; delivery retries with backoff, and once retries are exhausted the job is marked failed and the user is not told.

### Confirm the reset

1. `confirmReset` hashes the token and loads its unexpired row. No row: `400 token_invalid`.
2. `validatePassword` checks the password policy. Failure: `422` naming the failed rule.
3. In one transaction, `confirmReset` writes `users.password_hash`, deletes the token row and calls `revokeSessions` for the user.
4. `confirmReset` emits `user.password_changed`.

**Outcome:** `204`; the user is signed out on every device and must sign in with the new password.

## State and dependencies

- **Owns:** `password_reset_tokens` ([tech/backend](../tech/backend.md#data-model)).
- **Uses:** `users.password_hash` and sessions, owned by [sign-in](sign-in.md); the email queue ([tech/email](../tech/email.md)).
- **Emits / consumes:** emits `user.password_changed`, which [security notifications](security-notifications.md) consumes to send a "your password changed" email.

## Important constraints

- A token is single-use and expires ([Token expiry](../../openspec/specs/password-reset/spec.md#requirement-token-expiry)).
- Known and unknown emails get the same response ([No account enumeration](../../openspec/specs/password-reset/spec.md#requirement-no-account-enumeration)).
- Requests are rate-limited per IP and per email ([Rate limits](../../openspec/specs/password-reset/spec.md#requirement-rate-limits)).

## Failures and limitations

- Expired or used link: the page shows "This link has expired" with a button to request a new one.
- Email provider down: the job retries with backoff; the request still returns `202`, so the user only sees no email arrive.
- SSO accounts get no email and no error; support resets them in the identity provider.

## Before changing

- Store only the token hash; the raw token exists only in the email.
- Keep the password write, token delete and session revoke in one transaction; a partial run leaves a usable token or live sessions.
- Every early return in `requestReset` must keep the same `202` response, or it reveals which emails have accounts.

## Implementation map

| Responsibility | Location |
| --- | --- |
| Routes | `src/auth/routes.ts` `resetRequestRoute`, `resetConfirmRoute` |
| Request and confirm | `src/auth/password-reset.ts` `requestReset`, `createResetToken`, `confirmReset` |
| Password policy | `src/auth/password-policy.ts` `validatePassword` |
| Session revoke | `src/auth/sessions.ts` `revokeSessions` |
| Email | `src/email/jobs/send-reset-email.ts` `sendResetEmail` |
| State / storage | `password_reset_tokens`, [tech/backend](../tech/backend.md#data-model) |
| Verification | `tests/auth/password-reset.test.ts` |
