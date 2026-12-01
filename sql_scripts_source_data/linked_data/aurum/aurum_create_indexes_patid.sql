-- Authored by David Hippisley-Cox
-- project: sql_scripts_source_data
-- analysis plan version: NA
-- idx_patid
CREATE INDEX idx_patid ON death_patient (patid);

CREATE INDEX idx_patid ON ethnicity_record (patid);

CREATE INDEX idx_patid ON hes_ccare (patid);

CREATE INDEX idx_patid ON hes_diagnosis_epi (patid);

CREATE INDEX idx_patid ON hes_diagnosis_hosp (patid);

CREATE INDEX idx_patid ON hes_episodes (patid);

CREATE INDEX idx_patid ON hes_hospital (patid);

CREATE INDEX idx_patid ON hes_hrg (patid);

CREATE INDEX idx_patid ON hes_maternity (patid);

ALTER TABLE hes_patient
ADD PRIMARY KEY (patid);

CREATE INDEX idx_patid ON hes_primary_diag_hosp (patid);

CREATE INDEX idx_patid ON hes_procedures_epi (patid);

CREATE INDEX idx_patid ON hesae_attendance (patid);

CREATE INDEX idx_patid ON hesae_diagnosis (patid);

CREATE INDEX idx_patid ON hesae_hrg (patid);

CREATE INDEX idx_patid ON hesae_investigation (patid);

CREATE INDEX idx_patid ON hesae_pathway (patid);

CREATE INDEX idx_patid ON hesae_patient (patid);

CREATE INDEX idx_patid ON hesae_treatment (patid);

ALTER TABLE hesop_patient
ADD PRIMARY KEY (patid);

ALTER TABLE linkage_eligibility
ADD PRIMARY KEY (patid);

ALTER TABLE patient_2019_imd
ADD PRIMARY KEY (patid);

CREATE INDEX idx_patid_attendkey ON hesop_appointment (patid, attendkey);

CREATE INDEX idx_patid_attendkey ON hesop_operation (patid, attendkey);

CREATE INDEX idx_patid_attendkey ON hesop_patient_pathway (patid, attendkey);
