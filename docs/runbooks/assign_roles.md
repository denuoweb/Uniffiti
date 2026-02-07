# Runbook: Assign User Roles

1. Ensure user is created in Firebase Auth via email-link sign-in.
2. Upsert `/users/{uid}` with:
- `university_id`
- `email`
- `role` (`reporter|maintenance|admin`)
3. Confirm tenant match and role in web maintenance state.
