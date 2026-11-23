-- Authored by David Hippisley-Cox
-- project: transfer_databases
-- analysis plan version: NA
USE aurum_dev;

--- after copying TABLESPACE (robocopy)
SET
  SESSION foreign_key_checks = 0;

ALTER TABLE aurum_dev.consultation IMPORT TABLESPACE;

ALTER TABLE aurum_dev.drugissue IMPORT TABLESPACE;

ALTER TABLE aurum_dev.observation IMPORT TABLESPACE;

ALTER TABLE aurum_dev.patient IMPORT TABLESPACE;

ALTER TABLE aurum_dev.practice IMPORT TABLESPACE;

ALTER TABLE aurum_dev.referral IMPORT TABLESPACE;

ALTER TABLE aurum_dev.staff IMPORT TABLESPACE;

ALTER TABLE aurum_dev.problem IMPORT TABLESPACE;
