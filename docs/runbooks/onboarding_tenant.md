# Runbook: Onboard University Tenant

1. Create `/universities/{university_id}` document.
2. Set required fields:
- `display_name`
- `allowed_email_domains`
- `map_center_lat`, `map_center_lng`
- `map_default_zoom`
- `subscription_status` (`inactive|trial|active`)
- `map_visibility` (`public|private`)
3. Verify domain resolution by testing `registerDevice` with a user from allowed domains.
4. Optionally seed initial maintenance users in `/users/{uid}` with role `maintenance`.
