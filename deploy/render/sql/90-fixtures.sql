-- Invented names and product identifiers. Never reuse an operational dataset here.
INSERT INTO medications(medication_id,item_name,entp_name,class_name,material_name,edi_code)
VALUES ('DEMO001','예시약 파랑','제때약 데모','가상 품목','데모 성분 파랑','999000001');
INSERT INTO medications(medication_id,item_name,entp_name,class_name,material_name,edi_code)
VALUES ('DEMO002','예시약 노랑','제때약 데모','가상 품목','데모 성분 노랑','999000002');
COMMIT;
