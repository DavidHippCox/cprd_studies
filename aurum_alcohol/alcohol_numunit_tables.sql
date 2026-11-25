USE aurum_alcohol;

DROP TABLE IF EXISTS alcohol_checkupd_medcodeid_numunitid;

CREATE TABLE alcohol_checkupd_medcodeid_numunitid AS
SELECT
  o.medcodeid,
  o.numunitid,
  COUNT(*) AS numunitid_count
FROM
  alcohol_observation AS o
  INNER JOIN v0_alcohol_codes_aurum AS c ON o.medcodeid = c.MedCodeId
WHERE
  c.alc_category = 'check_upd'
GROUP BY
  o.medcodeid,
  o.numunitid;

ALTER TABLE alcohol_checkupd_medcodeid_numunitid
ADD COLUMN medcodeid_term TEXT,
ADD COLUMN numunitid_term TEXT;

UPDATE alcohol_checkupd_medcodeid_numunitid AS a
LEFT JOIN v0_alcohol_codes_aurum AS c ON a.medcodeid = c.MedCodeId
LEFT JOIN aurum_test.numunit AS n ON a.numunitid = n.numunitid
SET
  a.medcodeid_term = c.Term,
  a.numunitid_term = n.description;

DROP TABLE IF EXISTS alcohol_checkupd_numunitid;

CREATE TABLE alcohol_checkupd_numunitid AS
SELECT
  numunitid,
  SUM(numunitid_count) AS numunit_count,
  MAX(numunitid_term) AS description
FROM
  alcohol_checkupd_medcodeid_numunitid
GROUP BY
  numunitid;