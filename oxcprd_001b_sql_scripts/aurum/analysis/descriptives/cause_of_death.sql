-- Authored by David Hippisley-Cox
-- project: aurum_oxcprd_001b
-- analysis plan version: 3.x (to be specified)
/*
Cause of deaths descriptives for paper: 
Originally only included deaths that were within observation period/ person time
i.e between latest_2 and earliest_4.
Many died after their practice last collection date or after their registration date.
Therefore, describing causes of death will be within study period i.e. 1998-02-01 to 2024.06.24.

All time to death analyses will still use observation period defined in analysis plan 3.x
*/
USE aurum_oxcprd_001b;

DROP TABLE A_cause_of_death;

CREATE TABLE A_cause_of_death AS
SELECT
  ap.patid,
  ap.gender,
  ap.yob_date,
  ap.cprd_death,
  ap.ons_death,
  ap.merged_death,
  ap.ethnic_6,
  ap.patid_imd,
  ap.dementia_index_date,
  ap.latest_2,
  ap.earliest_4,
  ap.dementia_subtype,
  CASE
    WHEN di.icd10 IS NOT NULL THEN 1
    ELSE 0
  END AS hes_flag,
  dp.icd9_orig_mention_1,
  dp.icd9_orig_mention_2,
  dp.icd9_orig_mention_3,
  dp.icd9_orig_mention_4,
  dp.icd9_orig_mention_5,
  dp.icd9_orig_mention_6,
  dp.icd9_orig_mention_7,
  dp.icd9_orig_mention_8,
  dp.icd9_orig_mention_9,
  dp.icd9_orig_mention_10,
  dp.icd9_orig_mention_11,
  dp.icd9_orig_mention_12,
  dp.icd9_orig_mention_13,
  dp.icd9_orig_mention_14,
  dp.icd9_orig_mention_15,
  dp.s_cod_code_1,
  dp.s_cod_code_2,
  dp.s_cod_code_3,
  dp.s_cod_code_4,
  dp.s_cod_code_5,
  dp.s_cod_code_6,
  dp.s_cod_code_7,
  dp.s_cod_code_8,
  dp.s_cod_code_9,
  dp.s_cod_code_10,
  dp.s_cod_code_11,
  dp.s_cod_code_12,
  dp.s_cod_code_13,
  dp.s_cod_code_14,
  dp.s_cod_code_15,
  dp.s_underlying_cod_icd10,
  dp.s_underlying_cod_icd9
FROM
  analysis_pop AS ap
  LEFT JOIN death_patient_deduplicated AS dp ON ap.patid = dp.patid
  LEFT JOIN dementia_index AS di ON ap.patid = di.patid
WHERE
  ap.group_ab = 'A';

/*
mariadb -u root -p -D aurum_oxcprd_001b --batch --raw -e "SELECT * FROM A_cause_of_death;" > "file_path\A_cause_of_death.txt"
*/
DROP TABLE b1_cause_of_death;

CREATE TABLE b1_cause_of_death AS
SELECT
  ap.patid,
  ap.gender,
  ap.yob_date,
  ap.cprd_death,
  ap.ons_death,
  ap.merged_death,
  ap.ethnic_6,
  ap.patid_imd,
  ap.dementia_index_date,
  ap.latest_2,
  ap.earliest_4,
  ap.dementia_subtype,
  CASE
    WHEN di.icd10 IS NOT NULL THEN 1
    ELSE 0
  END AS hes_flag,
  dp.icd9_orig_mention_1,
  dp.icd9_orig_mention_2,
  dp.icd9_orig_mention_3,
  dp.icd9_orig_mention_4,
  dp.icd9_orig_mention_5,
  dp.icd9_orig_mention_6,
  dp.icd9_orig_mention_7,
  dp.icd9_orig_mention_8,
  dp.icd9_orig_mention_9,
  dp.icd9_orig_mention_10,
  dp.icd9_orig_mention_11,
  dp.icd9_orig_mention_12,
  dp.icd9_orig_mention_13,
  dp.icd9_orig_mention_14,
  dp.icd9_orig_mention_15,
  dp.s_cod_code_1,
  dp.s_cod_code_2,
  dp.s_cod_code_3,
  dp.s_cod_code_4,
  dp.s_cod_code_5,
  dp.s_cod_code_6,
  dp.s_cod_code_7,
  dp.s_cod_code_8,
  dp.s_cod_code_9,
  dp.s_cod_code_10,
  dp.s_cod_code_11,
  dp.s_cod_code_12,
  dp.s_cod_code_13,
  dp.s_cod_code_14,
  dp.s_cod_code_15,
  dp.s_underlying_cod_icd10,
  dp.s_underlying_cod_icd9
FROM
  analysis_pop AS ap
  LEFT JOIN death_patient_deduplicated AS dp ON ap.patid = dp.patid
  LEFT JOIN dementia_index AS di ON ap.patid = di.patid
WHERE
  ap.group_ab = 'B1';

/*
mariadb -u root -p -D aurum_oxcprd_001b --batch --raw -e "SELECT * FROM b1_cause_of_death;" > "file_path\B1_cause_of_death.txt"
*/
DROP TABLE B2_cause_of_death;

CREATE TABLE B2_cause_of_death AS
SELECT
  ap.patid,
  ap.gender,
  ap.yob_date,
  ap.cprd_death,
  ap.ons_death,
  ap.merged_death,
  ap.ethnic_6,
  ap.patid_imd,
  ap.dementia_index_date,
  ap.latest_2,
  ap.earliest_4,
  ap.dementia_subtype,
  CASE
    WHEN di.icd10 IS NOT NULL THEN 1
    ELSE 0
  END AS hes_flag,
  dp.icd9_orig_mention_1,
  dp.icd9_orig_mention_2,
  dp.icd9_orig_mention_3,
  dp.icd9_orig_mention_4,
  dp.icd9_orig_mention_5,
  dp.icd9_orig_mention_6,
  dp.icd9_orig_mention_7,
  dp.icd9_orig_mention_8,
  dp.icd9_orig_mention_9,
  dp.icd9_orig_mention_10,
  dp.icd9_orig_mention_11,
  dp.icd9_orig_mention_12,
  dp.icd9_orig_mention_13,
  dp.icd9_orig_mention_14,
  dp.icd9_orig_mention_15,
  dp.s_cod_code_1,
  dp.s_cod_code_2,
  dp.s_cod_code_3,
  dp.s_cod_code_4,
  dp.s_cod_code_5,
  dp.s_cod_code_6,
  dp.s_cod_code_7,
  dp.s_cod_code_8,
  dp.s_cod_code_9,
  dp.s_cod_code_10,
  dp.s_cod_code_11,
  dp.s_cod_code_12,
  dp.s_cod_code_13,
  dp.s_cod_code_14,
  dp.s_cod_code_15,
  dp.s_underlying_cod_icd10,
  dp.s_underlying_cod_icd9
FROM
  analysis_pop AS ap
  LEFT JOIN death_patient_deduplicated AS dp ON ap.patid = dp.patid
  LEFT JOIN dementia_index AS di ON ap.patid = di.patid
WHERE
  ap.B2_flag = '1';

/*
mariadb -u root -p -D aurum_oxcprd_001b --batch --raw -e "SELECT * FROM B2_cause_of_death;" > "file_path\B2_cause_of_death.txt"
*/
