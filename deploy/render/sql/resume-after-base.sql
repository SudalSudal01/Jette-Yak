-- Generated from the ten documented SQL sources; portfolio sandbox only.
-- Oracle DDL commits implicitly. On failure inspect the named step before rerunning.
DECLARE
  j_guard PLS_INTEGER;
  j_step PLS_INTEGER := 0;
BEGIN
  IF SYS_CONTEXT('USERENV','SESSION_USER') <> 'ADMIN'
     OR UPPER(SYS_CONTEXT('USERENV','SERVICE_NAME')) NOT LIKE '%JETTEDEMO%' THEN
    RAISE_APPLICATION_ERROR(-20001,'Expected ADMIN of the dedicated JETTEDEMO database');
  END IF;
  SELECT COUNT(*) INTO j_guard FROM all_tables WHERE owner='JETTE_DEMO';
  IF j_guard <> 15 THEN RAISE_APPLICATION_ERROR(-20002,'Expected exactly the fifteen base tables'); END IF;
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM JETTE_DEMO.DEMO_GUEST_QUOTA' INTO j_guard;
  IF j_guard <> 0 THEN RAISE_APPLICATION_ERROR(-20002,'Guest quota already populated'); END IF;
  SELECT COUNT(*) INTO j_guard FROM all_sequences WHERE sequence_owner='JETTE_DEMO' AND sequence_name IN ('FAMILY_SEQ','COMMUNITY_POSTS_SEQ');
  IF j_guard <> 1 THEN RAISE_APPLICATION_ERROR(-20002,'Expected base sequence only'); END IF;
  EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = JETTE_DEMO';
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> 'JETTE_DEMO' THEN
    RAISE_APPLICATION_ERROR(-20003,'Wrong schema, no changes made');
  END IF;
  j_step := 21;
  EXECUTE IMMEDIATE q'~INSERT INTO demo_guest_quota(quota_id, admitted) VALUES (1,0)~';
  -- 20260922_community.sql
  j_step := 22;
  EXECUTE IMMEDIATE q'~CREATE SEQUENCE community_posts_seq START WITH 1 INCREMENT BY 1 NOCACHE~';
  j_step := 23;
  EXECUTE IMMEDIATE q'~CREATE SEQUENCE community_comments_seq START WITH 1 INCREMENT BY 1 NOCACHE~';
  j_step := 24;
  EXECUTE IMMEDIATE q'~CREATE SEQUENCE community_reports_seq START WITH 1 INCREMENT BY 1 NOCACHE~';
  j_step := 25;
  EXECUTE IMMEDIATE q'~CREATE SEQUENCE community_attachments_seq START WITH 1 INCREMENT BY 1 NOCACHE~';
  j_step := 26;
  EXECUTE IMMEDIATE q'~CREATE TABLE community_posts (
    post_id NUMBER PRIMARY KEY,
    user_id NUMBER NOT NULL REFERENCES users(user_id),
    medication_id VARCHAR2(20),
    medication_name VARCHAR2(150),
    category VARCHAR2(20) NOT NULL CHECK (category IN ('EXPERIENCE','QUESTION','SIDE_EFFECT','INFO_REPORT')),
    title VARCHAR2(150) NOT NULL,
    content CLOB NOT NULL,
    experience_duration VARCHAR2(50),
    age_group VARCHAR2(30),
    purpose VARCHAR2(100),
    occurrence_timing VARCHAR2(80),
    currently_taking NUMBER(1) DEFAULT 0 NOT NULL CHECK (currently_taking IN (0,1)),
    review_status VARCHAR2(20) DEFAULT 'NOT_REQUIRED' NOT NULL CHECK (review_status IN ('NOT_REQUIRED','PENDING','APPROVED','REJECTED')),
    status VARCHAR2(20) DEFAULT 'VISIBLE' NOT NULL CHECK (status IN ('VISIBLE','HIDDEN','DELETED')),
    moderated_by NUMBER REFERENCES users(user_id),
    moderated_at DATE,
    created_at DATE DEFAULT SYSDATE NOT NULL,
    updated_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_community_post_med FOREIGN KEY (medication_id) REFERENCES medications(medication_id)
)~';
  j_step := 27;
  EXECUTE IMMEDIATE q'~CREATE TABLE community_comments (
    comment_id NUMBER PRIMARY KEY,
    post_id NUMBER NOT NULL REFERENCES community_posts(post_id),
    user_id NUMBER NOT NULL REFERENCES users(user_id),
    content CLOB NOT NULL,
    status VARCHAR2(20) DEFAULT 'VISIBLE' NOT NULL CHECK (status IN ('VISIBLE','HIDDEN','DELETED')),
    created_at DATE DEFAULT SYSDATE NOT NULL,
    updated_at DATE DEFAULT SYSDATE NOT NULL
)~';
  j_step := 28;
  EXECUTE IMMEDIATE q'~CREATE TABLE community_post_helpful (
    post_id NUMBER NOT NULL REFERENCES community_posts(post_id),
    user_id NUMBER NOT NULL REFERENCES users(user_id),
    created_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_community_helpful PRIMARY KEY (post_id,user_id)
)~';
  j_step := 29;
  EXECUTE IMMEDIATE q'~CREATE TABLE community_attachments (
    attachment_id NUMBER PRIMARY KEY,
    post_id NUMBER NOT NULL REFERENCES community_posts(post_id),
    uploader_id NUMBER NOT NULL REFERENCES users(user_id),
    attachment_type VARCHAR2(10) NOT NULL CHECK (attachment_type IN ('IMAGE','FILE')),
    original_name VARCHAR2(255) NOT NULL,
    stored_name VARCHAR2(100) NOT NULL UNIQUE,
    content_type VARCHAR2(100) NOT NULL,
    file_size NUMBER NOT NULL CHECK (file_size >= 0),
    created_at DATE DEFAULT SYSDATE NOT NULL
)~';
  j_step := 30;
  EXECUTE IMMEDIATE q'~CREATE TABLE community_reports (
    report_id NUMBER PRIMARY KEY,
    reporter_id NUMBER NOT NULL REFERENCES users(user_id),
    target_type VARCHAR2(10) NOT NULL CHECK (target_type IN ('POST','COMMENT')),
    target_id NUMBER NOT NULL,
    reason VARCHAR2(30) NOT NULL CHECK (reason IN ('MISINFORMATION','DANGEROUS_ADVICE','DRUG_SALE','ADVERTISEMENT','ABUSE','PRIVACY','OTHER')),
    detail VARCHAR2(500),
    status VARCHAR2(20) DEFAULT 'PENDING' NOT NULL CHECK (status IN ('PENDING','RESOLVED','DISMISSED')),
    resolution_note VARCHAR2(500),
    resolved_by NUMBER REFERENCES users(user_id),
    resolved_at DATE,
    created_at DATE DEFAULT SYSDATE NOT NULL
)~';
  j_step := 31;
  EXECUTE IMMEDIATE q'~CREATE INDEX ix_community_posts_created ON community_posts(status,created_at DESC)~';
  j_step := 32;
  EXECUTE IMMEDIATE q'~CREATE INDEX ix_community_posts_med ON community_posts(medication_id,status)~';
  j_step := 33;
  EXECUTE IMMEDIATE q'~CREATE INDEX ix_community_comments_post ON community_comments(post_id,status,created_at)~';
  j_step := 34;
  EXECUTE IMMEDIATE q'~CREATE INDEX ix_community_reports_status ON community_reports(status,created_at)~';
  j_step := 35;
  EXECUTE IMMEDIATE q'~CREATE INDEX ix_community_attachments_post ON community_attachments(post_id,attachment_type,created_at)~';
  -- 20260922_medication_use_states.sql
  j_step := 36;
  EXECUTE IMMEDIATE q'~CREATE TABLE medication_use_states (
 user_id NUMBER NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
 registration_id VARCHAR2(50 BYTE) NOT NULL,
 use_status VARCHAR2(16 BYTE) NOT NULL,
 updated_at DATE DEFAULT SYSDATE NOT NULL,
 CONSTRAINT pk_medication_use_states PRIMARY KEY (user_id, registration_id),
 CONSTRAINT ck_medication_use_status CHECK (use_status IN ('ACTIVE','PAUSED','ENDED','STORED'))
)~';
  -- 20260923_community_attachments.sql
  j_step := 37;
  EXECUTE IMMEDIATE q'~CREATE SEQUENCE community_attachments_seq START WITH 1 INCREMENT BY 1 NOCACHE~';
  j_step := 38;
  EXECUTE IMMEDIATE q'~CREATE TABLE community_attachments (
    attachment_id NUMBER PRIMARY KEY,
    post_id NUMBER NOT NULL REFERENCES community_posts(post_id),
    uploader_id NUMBER NOT NULL REFERENCES users(user_id),
    attachment_type VARCHAR2(10) NOT NULL CHECK (attachment_type IN ('IMAGE','FILE')),
    original_name VARCHAR2(255) NOT NULL,
    stored_name VARCHAR2(100) NOT NULL UNIQUE,
    content_type VARCHAR2(100) NOT NULL,
    file_size NUMBER NOT NULL CHECK (file_size >= 0),
    created_at DATE DEFAULT SYSDATE NOT NULL
)~';
  j_step := 39;
  EXECUTE IMMEDIATE q'~CREATE INDEX ix_community_attachments_post ON community_attachments(post_id,attachment_type,created_at)~';
  -- 20260930_chat_history.sql
  j_step := 40;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE SEQUENCE chat_conversation_seq START WITH 1 INCREMENT BY 1 NOCACHE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 41;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE SEQUENCE chat_message_seq START WITH 1 INCREMENT BY 1 NOCACHE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 42;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE chat_conversations (
      conversation_id NUMBER(19) PRIMARY KEY,
      user_id NUMBER NOT NULL,
      title VARCHAR2(100 CHAR) NOT NULL,
      medication_id VARCHAR2(20 BYTE),
      created_at DATE DEFAULT SYSDATE NOT NULL,
      updated_at DATE DEFAULT SYSDATE NOT NULL,
      CONSTRAINT fk_chat_conversation_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
      CONSTRAINT fk_chat_conversation_med FOREIGN KEY (medication_id) REFERENCES medications(medication_id) ON DELETE SET NULL
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 43;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE chat_messages (
      message_id NUMBER(19) PRIMARY KEY,
      conversation_id NUMBER(19) NOT NULL,
      role VARCHAR2(10 BYTE) NOT NULL,
      content CLOB NOT NULL,
      payload_json CLOB,
      created_at DATE DEFAULT SYSDATE NOT NULL,
      CONSTRAINT fk_chat_message_conversation FOREIGN KEY (conversation_id)
        REFERENCES chat_conversations(conversation_id) ON DELETE CASCADE,
      CONSTRAINT ck_chat_message_role CHECK (role IN (''USER'', ''ASSISTANT''))
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 44;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_chat_conversation_user ON chat_conversations(user_id, updated_at)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 45;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_chat_message_conversation ON chat_messages(conversation_id, message_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  -- 20260930_ingredient_normalization.sql
  j_step := 46;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE SEQUENCE ingredient_master_seq START WITH 1 INCREMENT BY 1 NOCACHE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 47;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE ingredient_master (
      ingredient_id NUMBER(19) PRIMARY KEY,
      canonical_name VARCHAR2(500 BYTE) NOT NULL,
      normalized_name VARCHAR2(500 BYTE) NOT NULL,
      created_at DATE DEFAULT SYSDATE NOT NULL,
      updated_at DATE DEFAULT SYSDATE NOT NULL,
      CONSTRAINT uq_ingredient_master_normalized UNIQUE (normalized_name)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 48;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE ingredient_aliases (
      normalized_alias VARCHAR2(500 BYTE) PRIMARY KEY,
      ingredient_id NUMBER(19) NOT NULL,
      alias_name VARCHAR2(500 BYTE) NOT NULL,
      source VARCHAR2(20 BYTE) DEFAULT ''AUTO_EXACT'' NOT NULL,
      verified NUMBER(1) DEFAULT 1 NOT NULL,
      created_at DATE DEFAULT SYSDATE NOT NULL,
      CONSTRAINT fk_ingredient_alias_master FOREIGN KEY (ingredient_id)
        REFERENCES ingredient_master(ingredient_id),
      CONSTRAINT ck_ingredient_alias_verified CHECK (verified IN (0, 1))
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 49;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE medication_ingredients (
      medication_id VARCHAR2(20 BYTE) NOT NULL,
      normalized_raw_name VARCHAR2(500 BYTE) NOT NULL,
      raw_name VARCHAR2(500 BYTE) NOT NULL,
      ingredient_id NUMBER(19),
      match_status VARCHAR2(20 BYTE) DEFAULT ''EXACT'' NOT NULL,
      updated_at DATE DEFAULT SYSDATE NOT NULL,
      CONSTRAINT pk_medication_ingredients PRIMARY KEY (medication_id, normalized_raw_name),
      CONSTRAINT fk_med_ing_medication FOREIGN KEY (medication_id) REFERENCES medications(medication_id),
      CONSTRAINT fk_med_ing_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredient_master(ingredient_id),
      CONSTRAINT ck_med_ing_status CHECK (match_status IN (''EXACT'', ''ALIAS'', ''UNMATCHED''))
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 50;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE routine_medications ADD (medication_id VARCHAR2(20 BYTE))';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1430 THEN RAISE; END IF;
END;~';
  j_step := 51;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE routine_medications ADD CONSTRAINT fk_routine_medication FOREIGN KEY (medication_id) REFERENCES medications(medication_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE NOT IN (-2264, -2275) THEN RAISE; END IF;
END;~';
  j_step := 52;
  EXECUTE IMMEDIATE q'~DECLARE
  v_id NUMBER;
BEGIN
  FOR r IN (
    SELECT normalized_name, MIN(raw_name) KEEP (DENSE_RANK FIRST ORDER BY raw_name) raw_name
    FROM (
      SELECT TRIM(REGEXP_SUBSTR(m.material_name, '[^/;|]+', 1, LEVEL)) raw_name,
             LOWER(REGEXP_REPLACE(TRIM(REGEXP_SUBSTR(m.material_name, '[^/;|]+', 1, LEVEL)), '[[:space:][:punct:]]', '')) normalized_name
      FROM medications m
      WHERE m.material_name IS NOT NULL
      CONNECT BY LEVEL <= REGEXP_COUNT(m.material_name, '[/;|]') + 1
             AND PRIOR m.medication_id = m.medication_id
             AND PRIOR SYS_GUID() IS NOT NULL
      UNION ALL
      SELECT TRIM(ingr_a_name), LOWER(REGEXP_REPLACE(TRIM(ingr_a_name), '[[:space:][:punct:]]', ''))
      FROM medication_interactions WHERE ingr_a_name IS NOT NULL
      UNION ALL
      SELECT TRIM(ingr_b_name), LOWER(REGEXP_REPLACE(TRIM(ingr_b_name), '[[:space:][:punct:]]', ''))
      FROM medication_interactions WHERE ingr_b_name IS NOT NULL
    )
    WHERE normalized_name IS NOT NULL AND LENGTH(normalized_name) > 0
    GROUP BY normalized_name
  ) LOOP
    BEGIN
      SELECT ingredient_id INTO v_id FROM ingredient_aliases WHERE normalized_alias = r.normalized_name;
    EXCEPTION WHEN NO_DATA_FOUND THEN
      v_id := ingredient_master_seq.NEXTVAL;
      INSERT INTO ingredient_master (ingredient_id, canonical_name, normalized_name)
      VALUES (v_id, r.raw_name, r.normalized_name);
      INSERT INTO ingredient_aliases (normalized_alias, ingredient_id, alias_name, source, verified)
      VALUES (r.normalized_name, v_id, r.raw_name, 'AUTO_EXACT', 1);
    END;
  END LOOP;
END;~';
  j_step := 53;
  EXECUTE IMMEDIATE q'~MERGE INTO ingredient_aliases target
USING (
  SELECT label_normalized, MIN(material_ingredient_id) material_ingredient_id
  FROM (
    SELECT LOWER(REGEXP_REPLACE(TRIM(REGEXP_SUBSTR(m.item_name, '\(([^()]*)\)', 1, 1, NULL, 1)),
                                '[[:space:][:punct:]]', '')) label_normalized,
           material_alias.ingredient_id material_ingredient_id
    FROM medications m
    JOIN ingredient_aliases material_alias
      ON material_alias.verified = 1
     AND material_alias.normalized_alias =
         LOWER(REGEXP_REPLACE(TRIM(m.material_name), '[[:space:][:punct:]]', ''))
    WHERE REGEXP_COUNT(m.material_name, '[/;|]') = 0
      AND REGEXP_SUBSTR(m.item_name, '\(([^()]*)\)', 1, 1, NULL, 1) IS NOT NULL
      AND EXISTS (
        SELECT 1 FROM medication_interactions d
        WHERE LOWER(REGEXP_REPLACE(TRIM(d.ingr_a_name), '[[:space:][:punct:]]', '')) =
              LOWER(REGEXP_REPLACE(TRIM(REGEXP_SUBSTR(m.item_name, '\(([^()]*)\)', 1, 1, NULL, 1)), '[[:space:][:punct:]]', ''))
           OR (d.taboo_type = 4 AND LOWER(REGEXP_REPLACE(TRIM(d.ingr_b_name), '[[:space:][:punct:]]', '')) =
              LOWER(REGEXP_REPLACE(TRIM(REGEXP_SUBSTR(m.item_name, '\(([^()]*)\)', 1, 1, NULL, 1)), '[[:space:][:punct:]]', '')))
      )
  )
  WHERE label_normalized IS NOT NULL AND LENGTH(label_normalized) > 0
  GROUP BY label_normalized
  HAVING COUNT(DISTINCT material_ingredient_id) = 1
) link
ON (target.normalized_alias = link.label_normalized)
WHEN MATCHED THEN UPDATE SET
  target.ingredient_id = link.material_ingredient_id,
  target.source = 'PRODUCT_LABEL',
  target.verified = 1~';
  j_step := 54;
  EXECUTE IMMEDIATE q'~MERGE INTO medication_ingredients target
USING (
  WITH part_numbers AS (
    -- 제품별 계층 쿼리 대신 최대 성분 수만큼 번호를 한 번 생성
    SELECT LEVEL part_no FROM dual
    CONNECT BY LEVEL <= (
      SELECT NVL(MAX(REGEXP_COUNT(material_name, '[/;|]')), 0) + 1
      FROM medications
    )
  ), parsed AS (
    SELECT m.medication_id,
           TRIM(REGEXP_SUBSTR(m.material_name, '[^/;|]+', 1, n.part_no)) raw_name
    FROM medications m
    JOIN part_numbers n ON n.part_no <= REGEXP_COUNT(m.material_name, '[/;|]') + 1
    WHERE m.material_name IS NOT NULL
  ), grouped AS (
    SELECT medication_id,
           LOWER(REGEXP_REPLACE(raw_name, '[[:space:][:punct:]]', '')) normalized_name,
           MIN(raw_name) raw_name
    FROM parsed
    WHERE raw_name IS NOT NULL
    GROUP BY medication_id,
             LOWER(REGEXP_REPLACE(raw_name, '[[:space:][:punct:]]', ''))
  )
  SELECT p.medication_id, p.normalized_name, p.raw_name, a.ingredient_id,
         CASE
           WHEN a.ingredient_id IS NULL THEN 'UNMATCHED'
           WHEN a.source = 'AUTO_EXACT' THEN 'EXACT'
           ELSE 'ALIAS'
         END match_status
  FROM grouped p
  LEFT JOIN ingredient_aliases a
    ON a.normalized_alias = p.normalized_name AND a.verified = 1
  WHERE p.normalized_name IS NOT NULL
) source
ON (target.medication_id = source.medication_id
    AND target.normalized_raw_name = source.normalized_name)
WHEN MATCHED THEN UPDATE SET
  target.raw_name = source.raw_name,
  target.ingredient_id = source.ingredient_id,
  target.match_status = source.match_status,
  target.updated_at = SYSDATE
  WHERE target.raw_name <> source.raw_name
     OR DECODE(target.ingredient_id, source.ingredient_id, 0, 1) = 1
     OR target.match_status <> source.match_status
WHEN NOT MATCHED THEN INSERT (
  medication_id, normalized_raw_name, raw_name, ingredient_id, match_status, updated_at
) VALUES (
  source.medication_id, source.normalized_name, source.raw_name,
  source.ingredient_id, source.match_status, SYSDATE
)~';
  j_step := 55;
  EXECUTE IMMEDIATE q'~MERGE INTO routine_medications r
USING (
  SELECT normalized_item_name, MIN(medication_id) medication_id
  FROM (
    SELECT medication_id,
           LOWER(REGEXP_REPLACE(TRIM(item_name), '[[:space:][:punct:]]', '')) normalized_item_name,
           COUNT(*) OVER (PARTITION BY LOWER(REGEXP_REPLACE(TRIM(item_name), '[[:space:][:punct:]]', ''))) candidate_count
    FROM medications
  )
  WHERE candidate_count = 1
  GROUP BY normalized_item_name
) m
ON (r.medication_id IS NULL
    AND LOWER(REGEXP_REPLACE(TRIM(r.supplement_name), '[[:space:][:punct:]]', '')) = m.normalized_item_name)
WHEN MATCHED THEN UPDATE SET r.medication_id = m.medication_id~';
  j_step := 56;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_medication_ingredients_ing ON medication_ingredients(ingredient_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 57;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_ingredient_alias_ing ON ingredient_aliases(ingredient_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 58;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_routine_medication_id ON routine_medications(medication_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  -- 20261006_community_notifications.sql
  j_step := 59;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE community_comments ADD parent_comment_id NUMBER(19)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1430 THEN RAISE; END IF;
END;~';
  j_step := 60;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE community_comments ADD CONSTRAINT fk_community_comment_parent FOREIGN KEY (parent_comment_id) REFERENCES community_comments(comment_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2261 AND SQLCODE != -2264 AND SQLCODE != -2275 AND SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 61;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE community_posts ADD review_note VARCHAR2(500 CHAR)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1430 THEN RAISE; END IF;
END;~';
  j_step := 62;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE TABLE community_comment_helpful (
    comment_id NUMBER(19) NOT NULL,
    user_id NUMBER NOT NULL,
    created_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_community_comment_helpful PRIMARY KEY (comment_id,user_id),
    CONSTRAINT fk_comment_helpful_comment FOREIGN KEY (comment_id) REFERENCES community_comments(comment_id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_helpful_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
  )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 63;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE SEQUENCE user_notifications_seq START WITH 1 INCREMENT BY 1 NOCACHE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 64;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE TABLE user_notifications (
    notification_id NUMBER(19) PRIMARY KEY,
    user_id NUMBER NOT NULL,
    actor_id NUMBER,
    notification_type VARCHAR2(40 BYTE) NOT NULL,
    title VARCHAR2(150 CHAR) NOT NULL,
    content VARCHAR2(1000 CHAR) NOT NULL,
    target_type VARCHAR2(30 BYTE),
    target_id NUMBER(19),
    post_id NUMBER(19),
    read_at DATE,
    created_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_user_notification_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_user_notification_actor FOREIGN KEY (actor_id) REFERENCES users(user_id) ON DELETE SET NULL
  )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 65;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_community_comment_parent ON community_comments(post_id,parent_comment_id,status)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 66;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_user_notification_user ON user_notifications(user_id,read_at,created_at)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  -- 20261007_web_push.sql
  j_step := 67;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE SEQUENCE push_subscription_seq START WITH 1 INCREMENT BY 1 NOCACHE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 68;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE SEQUENCE push_delivery_seq START WITH 1 INCREMENT BY 1 NOCACHE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 69;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE user_push_subscriptions (
      subscription_id NUMBER(19) PRIMARY KEY,
      user_id NUMBER NOT NULL,
      endpoint VARCHAR2(2048 BYTE) NOT NULL,
      endpoint_hash VARCHAR2(64 BYTE) NOT NULL,
      public_key VARCHAR2(100 BYTE) NOT NULL,
      auth_secret VARCHAR2(30 BYTE) NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
      CONSTRAINT uq_push_endpoint UNIQUE(endpoint_hash),
      CONSTRAINT fk_push_user FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 70;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE push_deliveries (
      delivery_id NUMBER(19) PRIMARY KEY,
      subscription_id NUMBER(19) NOT NULL,
      dose_date VARCHAR2(10 BYTE) NOT NULL,
      dose_time VARCHAR2(5 BYTE) NOT NULL,
      reminder_kind VARCHAR2(3 BYTE) NOT NULL,
      status VARCHAR2(8 BYTE) NOT NULL,
      attempts NUMBER(1) DEFAULT 0 NOT NULL,
      next_attempt_at TIMESTAMP NOT NULL,
      lease_until TIMESTAMP,
      claim_token VARCHAR2(36 BYTE),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
      delivered_at TIMESTAMP,
      CONSTRAINT uq_push_delivery UNIQUE(subscription_id,dose_date,dose_time,reminder_kind),
      CONSTRAINT fk_push_delivery_sub FOREIGN KEY(subscription_id) REFERENCES user_push_subscriptions(subscription_id) ON DELETE CASCADE,
      CONSTRAINT ck_push_delivery_kind CHECK(reminder_kind IN (''PRE'',''DUE'')),
      CONSTRAINT ck_push_delivery_status CHECK(status IN (''PENDING'',''SENDING'',''RETRY'',''SENT'',''FAILED'')),
      CONSTRAINT ck_push_delivery_attempt CHECK(attempts BETWEEN 0 AND 3)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 71;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_push_user ON user_push_subscriptions(user_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 72;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_push_delivery_created ON push_deliveries(created_at)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  -- 20261007_community_web_push.sql
  j_step := 73;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE user_push_subscriptions ADD community_started_at TIMESTAMP DEFAULT SYS_EXTRACT_UTC(SYSTIMESTAMP) NOT NULL';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1430 THEN RAISE; END IF;
END;~';
  j_step := 74;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE '
    CREATE TABLE community_push_deliveries (
      notification_id NUMBER NOT NULL,
      subscription_id NUMBER(19) NOT NULL,
      status VARCHAR2(8 BYTE) NOT NULL,
      attempts NUMBER(1) DEFAULT 0 NOT NULL,
      next_attempt_at TIMESTAMP NOT NULL,
      lease_until TIMESTAMP,
      claim_token VARCHAR2(36 BYTE),
      created_at TIMESTAMP NOT NULL,
      delivered_at TIMESTAMP,
      CONSTRAINT pk_community_push PRIMARY KEY(notification_id,subscription_id),
      CONSTRAINT fk_comm_push_notification FOREIGN KEY(notification_id) REFERENCES user_notifications(notification_id) ON DELETE CASCADE,
      CONSTRAINT fk_comm_push_subscription FOREIGN KEY(subscription_id) REFERENCES user_push_subscriptions(subscription_id) ON DELETE CASCADE,
      CONSTRAINT ck_comm_push_status CHECK(status IN (''PENDING'',''SENDING'',''RETRY'',''SENT'',''FAILED'')),
      CONSTRAINT ck_comm_push_attempt CHECK(attempts BETWEEN 0 AND 3)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 75;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_comm_push_subscription ON community_push_deliveries(subscription_id)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  j_step := 76;
  EXECUTE IMMEDIATE q'~BEGIN
  EXECUTE IMMEDIATE 'CREATE INDEX ix_comm_push_created ON community_push_deliveries(created_at)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;~';
  -- 90-fixtures.sql
  j_step := 77;
  EXECUTE IMMEDIATE q'~INSERT INTO medications(medication_id,item_name,entp_name,class_name,material_name,edi_code)
VALUES ('DEMO001','예시약 파랑','제때약 데모','가상 품목','데모 성분 파랑','999000001')~';
  j_step := 78;
  EXECUTE IMMEDIATE q'~INSERT INTO medications(medication_id,item_name,entp_name,class_name,material_name,edi_code)
VALUES ('DEMO002','예시약 노랑','제때약 데모','가상 품목','데모 성분 노랑','999000002')~';
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('JETTE_DEMO_BOOTSTRAP_OK');
EXCEPTION WHEN OTHERS THEN
  ROLLBACK;
  RAISE_APPLICATION_ERROR(-20004, 'Demo bootstrap step ' || j_step || ': ' || SQLERRM, TRUE);
END;
/
