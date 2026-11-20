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
  AND ap.merged_death = ap.earliest_4 -- not censored for time to death anlaysis
  AND ap.merged_death > ap.dementia_index_date -- dot not include patients that died same day as cohort entry (as per analysis protocol v1)
  LEFT JOIN dementia_index AS di ON ap.patid = di.patid
WHERE
  ap.group_ab = 'A';

/*
mariadb -u root -p -D aurum_oxcprd_001b --batch --raw -e "SELECT * FROM A_cause_of_death;" > "file_path\A_cause_of_death_censored.txt"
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
  AND ap.merged_death = ap.earliest_4 -- not censored for time to death anlaysis
  AND ap.merged_death > ap.dementia_index_date -- dot not include patients that died same day as cohort entry (as per analysis protocol v1)
  LEFT JOIN dementia_index AS di ON ap.patid = di.patid
WHERE
  ap.group_ab = 'B1';

/*
mariadb -u root -p -D aurum_oxcprd_001b --batch --raw -e "SELECT * FROM b1_cause_of_death;" > "file_path\B1_cause_of_death_censored.txt"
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
  AND ap.merged_death = ap.earliest_4 -- not censored for time to death anlaysis
  AND ap.merged_death > ap.dementia_index_date -- dot not include patients that died same day as cohort entry (as per analysis protocol v1)
  LEFT JOIN dementia_index AS di ON ap.patid = di.patid
WHERE
  ap.B2_flag = '1';

/*
mariadb -u root -p -D aurum_oxcprd_001b --batch --raw -e "SELECT * FROM B2_cause_of_death;" > "file_path\B2_cause_of_death_censored.txt"
*/
