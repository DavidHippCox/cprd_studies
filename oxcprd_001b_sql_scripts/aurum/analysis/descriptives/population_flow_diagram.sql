-- Population flow diagram:
-- 1.
-- people with an alcohol code and dementia code (including MCI)
SELECT
  COUNT(*)
FROM
  patient;

-- 1754445
-- 2.
/*
number of patients after 01_patient.sql 

patients practice-time is at least 12 months
English practices only (i.e linkage with hes_apc, hes_op, lsoa_e, ons_death_e)
acceptable flag = 1
gender/sex is male or female
no mci or dementia before 40 or first dementia/mci after 100, 
first reg less than 100 years old
first reg after 1900-01-01
*/
SELECT
  COUNT(*)
FROM
  preproc_patient_candidates;

-- 1353809
/*
3. 
03a_dementia_index.sql

dementia before 100
and first dementia event is between latest_2 and earliest_4

*/
SELECT
  COUNT(DISTINCT patid)
FROM
  dementia_index;

-- 788168
/*
4.
number of patients after 03b_alcohol_append_hes.sql

- number of patients with valid, quality checked alcohol recordings 
that indicate either alcohol consumption in units per week 
or alcohol use disorder/ alcohol dependence (after the age of 18)

(no extreme values e.g greater than 300 units per week) from primary care records

*/
SELECT
  COUNT(DISTINCT alc.patid)
FROM
  preproc_alcohol_events AS alc
  INNER JOIN dementia_index AS d ON d.patid = alc.patid
WHERE
  alc_category_status = 'accept';

-- 757184
/*
5.
03b_patient_alcohol_dementia.sql

Patients that have alcohol record prior (or equal) to dementia incidence
*/
SELECT
  COUNT(*)
FROM
  preproc_patient_alcohol_dementia
WHERE
  prior_alcohol_event_flag = 1;

-- 728555
/*
6.
03b_patient_alcohol_dementia.sql
Reverse-causation exclusion:
Exclude patients with an increase in maximum alcohol category
during the year preceding dementia diagnosis.

Retain patients with alcohol-related dementia regardless of
reverse-causation status.
*/
SELECT
  COUNT(*)
FROM
  preproc_patient_alcohol_dementia
WHERE
  (
    prior_alcohol_event_flag = 1
    AND alc_category_reverse_causation_flag = 0
  )
  OR alcohol_dementia_flag = 1;

-- 711320
/*
7.
Count by alcohol group, including patients without an earlier category.
COUNT(*) includes NULL categories; COUNT(column) does not.
*/
SELECT
  earlier_highest_alc_category,
  COUNT(*) AS n_patients
FROM
  preproc_patient_alcohol_dementia
WHERE
  prior_alcohol_event_flag = 1
  AND alc_category_reverse_causation_flag = 0
  AND alcohol_dementia_flag = 0
GROUP BY
  earlier_highest_alc_category;

/*
+------------------------------+-------------------------------------+
| earlier_highest_alc_category | n_patients                          |
+------------------------------+-------------------------------------+
| NULL                         |                               33288 |
| aud                          |                               55599 |
| heavy-drinker                |                               80273 |
| light-moderate               |                               77728 |
| non-drinker                  |                              190083 |
| trivial-drinker              |                              262515 |
+------------------------------+-------------------------------------+
*/
SELECT
  COUNT(*)
FROM
  preproc_patient_alcohol_dementia
WHERE
  alcohol_dementia_flag = 1;

/*
+----------+
| count(*) |
+----------+
|    11834 |
+----------+
*/
/*
Adding alcohol-related dementia to AUD gives the following counts.
The NULL group remains visible here and is excluded from analysis_pop.

+------------------------------+-------------------------------------+
| alc_category                 | n_patients                          |
+------------------------------+-------------------------------------+
| NULL                         |                               33288 |
| aud                          |                               67433 |
| heavy-drinker                |                               80273 |
| light-moderate               |                               77728 |
| non-drinker                  |                              190083 |
| trivial-drinker              |                              262515 |
+------------------------------+-------------------------------------+
*/
/*
8.
Final analysis population:
Retain groups A and B1; B2 is a subset of B1.
Exclude missing earlier alcohol category, heavy and light-moderate drinkers,
while retaining alcohol-related dementia regardless of earlier category.


*/
SELECT
  COUNT(*)
FROM
  analysis_pop;

-- 520031
SELECT
  group_ab,
  COUNT(group_ab)
FROM
  analysis_pop
GROUP BY
  group_ab;

/*
+----------+-----------------+
| group_ab | COUNT(group_ab) |
+----------+-----------------+
| A        |          452598 |
| B1       |           67433 |
+----------+-----------------+
*/
SELECT
  COUNT(*)
FROM
  analysis_pop
WHERE
  b2_flag = 1;

-- 11834
