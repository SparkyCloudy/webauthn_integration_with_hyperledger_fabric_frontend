# Sprint 1 QA Matrix - Identity Bootstrap + Admin Provisioning

## Critical scenarios
1. Login with allowed domain (`@gmail.com`) and pre-registered account.
2. Login with allowed domain (`@pnb.ac.id`) and pre-registered account.
3. Login with unsupported domain is blocked.
4. Authenticated user without enrollment is redirected to `/enrollment`.
5. Authenticated user with completed enrollment is redirected to `/dashboard`.
6. Enrollment form rejects empty ID/secret.
7. Enrollment form rejects too-short secret.
8. Retry limit reaches lock state after configured threshold.
9. Locked enrollment state blocks further submission.
10. Successful first-device verification marks enrollment complete and unlocks dashboard.
11. Sign out clears session token and returns to `/auth`.
12. Admin user sees `/admin/provisioning` access from dashboard.
13. Non-admin user access to `/admin/provisioning` is blocked and redirected.
14. Admin provisioning form rejects unsupported email domains.
15. Admin provisioning submit shows deterministic submitting/success/error states.
16. Successful admin provisioning shows credential dispatch status (sent/pending).

## Negative / abuse cases
1. Replay enrollment credential after completion -> reject.
2. Use malformed enrollment ID -> reject with explicit message.
3. Attempt enrollment while signed out -> block and redirect.
4. Refresh browser in pending enrollment state -> keep enrollment gate.
5. Refresh browser in completed state -> keep dashboard access.
6. Non-admin token attempts provisioning API call -> `403`.
7. Admin submits duplicate already-provisioned email -> `409` with readable message.
8. Admin submits malformed domain alias edge case -> `400` validation message.

## UX acceptance checks
1. Loading states are visible during async actions.
2. Error messages are actionable and specific.
3. Enrollment lockout message clearly instructs admin re-issue path.
4. Domain policy is visible on login page.
5. Provisioning result card displays email, role, status, and credential dispatch outcome.
