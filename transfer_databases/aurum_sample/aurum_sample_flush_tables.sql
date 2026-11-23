-- Authored by David Hippisley-Cox
-- project: transfer_databases
-- analysis plan version: NA
USE aurum_dev;

FLUSH TABLES aurum_dev.consultation,
aurum_dev.drugissue,
aurum_dev.observation,
aurum_dev.patient,
aurum_dev.practice,
aurum_dev.referral,
aurum_dev.staff,
aurum_dev.problem FOR export;