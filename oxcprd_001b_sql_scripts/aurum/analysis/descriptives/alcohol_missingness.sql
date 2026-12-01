-- Authored by David Hippisley-Cox
-- Project: aurum_oxcprd_001b
-- Analysis plan version: 3.2
--
-- Use: At start supplement 
-- Descriptives before any quality checks of patient or alcohol measures 
-- i.e before 01_patient.sql and subsequent scripts
-- Comparison of dementia/MCI patients with and without
-- an alcohol record before or on their diagnosis date.
--
-- alcohol_record_pre_diagnosis:
--   1 = Alcohol record before/on diagnosis
--   0 = No alcohol record before/on diagnosis
-- =====================================================
-- 0. denominator i.e those that have a dementia or mci diagnosis
-- =====================================================
SELECT
  COUNT(*)
FROM
  dementia_patids;

/*
2311890
*/
-- =====================================================
-- 1. Create dementia alcohol record status cohort
-- =====================================================
DROP TABLE IF EXISTS aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis;

CREATE TABLE aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis AS
SELECT
  d.patid,
  d.eventdate,
  CASE
    WHEN EXISTS (
      SELECT
        1
      FROM
        aurum_oxcprd_001b.alcohol_patids AS a
      WHERE
        a.patid = d.patid
        AND a.eventdate <= d.eventdate
    ) THEN 1
    ELSE 0
  END AS alcohol_record_pre_diagnosis
FROM
  (
    SELECT
      patid,
      MIN(eventdate) AS eventdate
    FROM
      aurum_oxcprd_001b.dementia_patids
    GROUP BY
      patid
  ) AS d;

-- =====================================================
-- 2. Create indexes
-- =====================================================
CREATE INDEX idx_patid ON aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis (patid);

CREATE INDEX idx_alcohol_record_pre_diagnosis ON aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis (alcohol_record_pre_diagnosis);

-- =====================================================
-- 3. Add demographics and linkage eligibility
-- =====================================================
ALTER TABLE aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
ADD COLUMN e2019_imd_20 INT,
ADD COLUMN gender TINYINT,
ADD COLUMN acceptable TINYINT,
ADD COLUMN age_diagnosis INT,
ADD COLUMN ethnic_6 TINYINT,
ADD COLUMN hes_apc_e TINYINT,
ADD COLUMN ons_death_e TINYINT,
ADD COLUMN lsoa_e TINYINT,
ADD COLUMN hes_op_e TINYINT;

-- =====================================================
-- 4. Populate demographic variables
-- =====================================================
UPDATE aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis AS m
LEFT JOIN aurum_linked.patient_2019_imd AS imd ON m.patid = imd.patid
LEFT JOIN aurum_test.patient AS p ON m.patid = p.patid
LEFT JOIN aurum_linked.ethnicity_record AS eth ON m.patid = eth.patid
LEFT JOIN aurum_linked.linkage_eligibility AS le ON m.patid = le.patid
SET
  m.e2019_imd_20 = imd.e2019_imd_20,
  m.gender = p.gender,
  m.acceptable = p.acceptable,
  m.age_diagnosis = TIMESTAMPDIFF (YEAR, STR_TO_DATE(CONCAT(p.yob, '-01-01'), '%Y-%m-%d'), m.eventdate),
  m.ethnic_6 = eth.ethnic_6,
  m.hes_apc_e = le.hes_apc_e,
  m.ons_death_e = le.ons_death_e,
  m.lsoa_e = le.lsoa_e,
  m.hes_op_e = le.hes_op_e;

-- =====================================================
-- 5. Compare characteristics side by side
-- =====================================================
WITH
  patient_characteristics AS (
    SELECT
      alcohol_record_pre_diagnosis,
      'patid_imd' AS variable,
      CASE
        WHEN e2019_imd_20 BETWEEN 1 AND 4  THEN 1
        WHEN e2019_imd_20 BETWEEN 5 AND 8  THEN 2
        WHEN e2019_imd_20 BETWEEN 9 AND 12  THEN 3
        WHEN e2019_imd_20 BETWEEN 13 AND 16  THEN 4
        WHEN e2019_imd_20 BETWEEN 17 AND 20  THEN 5
        ELSE NULL
      END AS value
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'gender',
      gender
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'acceptable',
      acceptable
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'ethnic_6',
      ethnic_6
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'hes_apc_e',
      hes_apc_e
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'ons_death_e',
      ons_death_e
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'lsoa_e',
      lsoa_e
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
    UNION ALL
    SELECT
      alcohol_record_pre_diagnosis,
      'hes_op_e',
      hes_op_e
    FROM
      aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
  )
SELECT
  variable,
  value,
  SUM(
    CASE
      WHEN alcohol_record_pre_diagnosis = 1 THEN 1
      ELSE 0
    END
  ) AS alcohol_record_n,
  SUM(
    CASE
      WHEN alcohol_record_pre_diagnosis = 0 THEN 1
      ELSE 0
    END
  ) AS no_alcohol_record_n
FROM
  patient_characteristics
GROUP BY
  variable,
  value
ORDER BY
  variable,
  value;

/*
+-------------+-------+------------------+---------------------+
| variable    | value | alcohol_record_n | no_alcohol_record_n |
+-------------+-------+------------------+---------------------+
| acceptable  |     0 |            93284 |              179398 |
| acceptable  |     1 |          1479551 |              559657 |
| ethnic_6    |  NULL |            93284 |              179398 |
| ethnic_6    |     1 |            47658 |                8931 |
| ethnic_6    |     2 |            32622 |                8622 |
| ethnic_6    |     3 |             5868 |                1563 |
| ethnic_6    |     4 |          1263706 |              440662 |
| ethnic_6    |     5 |             1804 |                1218 |
| ethnic_6    |     6 |           127893 |               98661 |
| gender      |     1 |           678026 |              257819 |
| gender      |     2 |           894762 |              480959 |
| gender      |     3 |               10 |                   9 |
| gender      |     4 |               37 |                 268 |
| hes_apc_e   |  NULL |            33611 |               11975 |
| hes_apc_e   |     0 |             1850 |                1544 |
| hes_apc_e   |     1 |          1537374 |              725536 |
| hes_op_e    |  NULL |            33611 |               11975 |
| hes_op_e    |     0 |             1850 |                1544 |
| hes_op_e    |     1 |          1537374 |              725536 |
| lsoa_e      |  NULL |            33611 |               11975 |
| lsoa_e      |     0 |             4367 |               10198 |
| lsoa_e      |     1 |          1534857 |              716882 |
| ons_death_e |  NULL |            33611 |               11975 |
| ons_death_e |     0 |             1850 |                1544 |
| ons_death_e |     1 |          1537374 |              725536 |
| patid_imd   |  NULL |            40163 |               24232 |
| patid_imd   |     1 |           314124 |              146854 |
| patid_imd   |     2 |           315327 |              156376 |
| patid_imd   |     3 |           298226 |              147004 |
| patid_imd   |     4 |           301480 |              129936 |
| patid_imd   |     5 |           303515 |              134653 |
+-------------+-------+------------------+---------------------+
*/
-- =====================================================
-- 6. Compare mean age and SD at diagnosis
-- =====================================================
SELECT
  CASE
    WHEN alcohol_record_pre_diagnosis = 1 THEN 'Alcohol record before/on dementia'
    ELSE 'No alcohol record before/on dementia'
  END AS alcohol_group,
  COUNT(*) AS total_patients,
  ROUND(AVG (age_diagnosis), 2) AS mean_age_diagnosis,
  ROUND(STDDEV_SAMP(age_diagnosis), 2) AS sd_age_diagnosis
FROM
  aurum_oxcprd_001b.dementia_alcohol_record_status_pre_diagnosis
GROUP BY
  alcohol_record_pre_diagnosis
ORDER BY
  alcohol_record_pre_diagnosis DESC;

/*
+--------------------------------------+----------------+--------------------+------------------+
| alcohol_group                        | total_patients | mean_age_diagnosis | sd_age_diagnosis |
+--------------------------------------+----------------+--------------------+------------------+
| Alcohol record before/on dementia    |        1572835 |              78.90 |            12.38 |
| No alcohol record before/on dementia |         739055 |              81.62 |            11.31 |
+ --------------------------------------+----------------+--------------------+------------------+
*/
