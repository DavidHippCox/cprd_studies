-- Authored by David Hippisley-Cox
-- project: aurum_oxcprd_006
-- analysis plan version: NA
USE aurum_test;

/*
observations: 414,574,011
*/
CALL extract_by_code_to_table (
  'drugissue',
  'aurum_oxcprd_006',
  'antidepressant_codes_aurum',
  '1998-01-02',
  '2024-06-24',
  'patid,issuedate,prodcodeid',
  'antidepressant_drugissue',
  TRUE,
  TRUE
);

USE aurum_oxcprd_006;

CREATE INDEX idx_patid_issuedate ON antidepressant_drugissue (patid, issuedate);

DROP TABLE IF EXISTS aurum_oxcprd_006.antidepressant_patids;

/*
patients with antideperssants: 11,508,697
*/
CREATE TABLE aurum_oxcprd_006.antidepressant_patids AS
SELECT
  patid,
  MAX(issuedate) AS max_issuedate
FROM
  aurum_oxcprd_006.antidepressant_drugissue
GROUP BY
  patid;

ALTER TABLE aurum_oxcprd_006.antidepressant_patids
ADD PRIMARY KEY (patid);

/*
patients with antideperssants + criteria: 5,645,200
*/
DROP TABLE IF EXISTS aurum_oxcprd_006.candidate_patids;

CREATE TABLE aurum_oxcprd_006.candidate_patids AS
SELECT
  ap.patid,
  p.regstartdate,
  ap.max_issuedate
FROM
  aurum_oxcprd_006.antidepressant_patids AS ap
  INNER JOIN aurum_test.patient AS p ON p.patid = ap.patid
  INNER JOIN aurum_linked.linkage_eligibility AS le ON le.patid = p.patid
WHERE
  DATE_ADD(p.regstartdate, INTERVAL 12 MONTH) <= ap.max_issuedate
  -- assumes born on january first, may want to do interval 41 year. 
  AND DATE_ADD(MAKEDATE(p.yob, 1), INTERVAL 40 YEAR) <= ap.max_issuedate
  -- acceptable for analysis
  AND p.acceptable = 1
  -- only regular patients 
  AND p.patienttypeid = 3
  -- complete linkage for study
  AND le.hes_apc_e = 1
  AND le.ons_death_e = 1
  AND le.lsoa_e = 1
  AND le.hes_op_e = 1;

ALTER TABLE aurum_oxcprd_006.candidate_patids
ADD PRIMARY KEY (patid);
