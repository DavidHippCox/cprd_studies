-- Authored by David Hippisley-Cox
-- project: aurum_oxcprd_006
-- analysis plan version: NA
USE aurum_linked;

CALL extract_linked_by_patid_to_table_default ('death_patient', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('ethnicity_record', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_ccare', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_diagnosis_epi', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_diagnosis_hosp', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_episodes', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_hospital', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_hrg', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_maternity', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_patient', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_primary_diag_hosp', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hes_procedures_epi', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_attendance', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_diagnosis', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_hrg', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_investigation', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_pathway', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_patient', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesae_treatment', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesop_appointment', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesop_clinical', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesop_clinical_apptdate', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesop_operation', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesop_patient', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('hesop_patient_pathway', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('linkage_eligibility', 'aurum_oxcprd_006');

CALL extract_linked_by_patid_to_table_default ('patient_2019_imd', 'aurum_oxcprd_006');

CREATE TABLE aurum_oxcprd_006.practice_imd
SELECT
  *
FROM
  aurum_linked.practice_imd;

CREATE TABLE aurum_oxcprd_006.aurum_linkage_coverage_march_2026
SELECT
  *
FROM
  aurum_linked.aurum_linkage_coverage_march_2026;
