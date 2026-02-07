# Runbook: Toggle University Subscription

1. Call callable `adminSetUniversitySubscription` as platform admin.
2. Set `subscriptionStatus` to one of:
- `inactive`
- `trial`
- `active`
3. Verify maintenance controls are disabled for `inactive` tenants.
