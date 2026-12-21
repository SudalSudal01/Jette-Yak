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
  SELECT COUNT(*) INTO j_guard FROM all_tables WHERE owner='JETTE_DEMO' AND table_name IN ('CHAT_CONVERSATIONS','CHAT_MESSAGES','INGREDIENT_MASTER','INGREDIENT_ALIASES','MEDICATION_INGREDIENTS','MEDICATION_USE_STATES');
  IF j_guard <> 6 THEN RAISE_APPLICATION_ERROR(-20002,'Expected preceding migrations'); END IF;
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM JETTE_DEMO.MEDICATIONS' INTO j_guard;
  IF j_guard <> 0 THEN RAISE_APPLICATION_ERROR(-20002,'Expected empty medication catalog'); END IF;
  EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = JETTE_DEMO';
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> 'JETTE_DEMO' THEN
    RAISE_APPLICATION_ERROR(-20003,'Wrong schema, no changes made');
  END IF;
  -- No legacy records exist in this demo, so no legacy backfill is needed.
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
