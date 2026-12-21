Run the scripts only in an empty dedicated schema. Original migration source is
`backend/src/main/resources/db`. Run `00-base.sql`, then the original scripts
in this dependency order, then `90-fixtures.sql`.

1. 20260922_community.sql
2. 20260922_medication_use_states.sql
3. 20260923_community_attachments.sql
4. 20260930_chat_history.sql
5. 20260930_ingredient_normalization.sql
6. 20261006_community_notifications.sql
7. 20261007_web_push.sql
8. 20261007_community_web_push.sql

The ingredient statistics and full catalog backfill are not required for the
small demonstrator. The original ingredient migration is intentionally run
before the small synthetic catalog is seeded. No live data or passwords are
included. An Oracle end-to-end run is still a release gate.
