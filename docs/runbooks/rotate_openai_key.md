# Runbook: Rotate OpenAI API Key

1. Set new Functions secret/config value for `OPENAI_API_KEY`.
2. Redeploy Functions.
3. Validate submission processing with one known test submission.
4. Monitor failed submissions for 15 minutes after rotation.
