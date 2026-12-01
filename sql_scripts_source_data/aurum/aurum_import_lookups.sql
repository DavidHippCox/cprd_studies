-- Project: sql_scripts_source_data
-- CPRD Aurum September 2024 lookup tables.
-- Render this file with render_paths.ps1 before running.
USE aurum_test;

-- The files contain literal backslashes and quotes in text fields.
-- Existing rows with matching lookup IDs are retained on reruns.
CREATE TABLE IF NOT EXISTS cons_source (
  conssourceid INT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (conssourceid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/ConsSource.txt' IGNORE INTO TABLE cons_source CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (conssourceid, description);

CREATE TABLE IF NOT EXISTS emis_code_cat (
  emiscodecatid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (emiscodecatid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/EmisCodeCat.txt' IGNORE INTO TABLE emis_code_cat CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (emiscodecatid, description);

CREATE TABLE IF NOT EXISTS gender (
  genderid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (genderid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/Gender.txt' IGNORE INTO TABLE gender CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (genderid, description);

CREATE TABLE IF NOT EXISTS job_cat (
  jobcatid SMALLINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (jobcatid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/JobCat.txt' IGNORE INTO TABLE job_cat CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (jobcatid, description);

CREATE TABLE IF NOT EXISTS num_unit (
  numunitid SMALLINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (numunitid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/NumUnit.txt' IGNORE INTO TABLE num_unit CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (numunitid, description);

CREATE TABLE IF NOT EXISTS obs_type (
  obstypeid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (obstypeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/ObsType.txt' IGNORE INTO TABLE obs_type CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (obstypeid, description);

CREATE TABLE IF NOT EXISTS org_type (
  orgtypeid SMALLINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (orgtypeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/OrgType.txt' IGNORE INTO TABLE org_type CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (orgtypeid, description);

CREATE TABLE IF NOT EXISTS parent_prob_rel (
  parentprobrelid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (parentprobrelid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/ParentProbRel.txt' IGNORE INTO TABLE parent_prob_rel CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (parentprobrelid, description);

CREATE TABLE IF NOT EXISTS patient_type (
  patienttypeid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (patienttypeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/PatientType.txt' IGNORE INTO TABLE patient_type CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (patienttypeid, description);

CREATE TABLE IF NOT EXISTS prob_status (
  probstatusid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (probstatusid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/ProbStatus.txt' IGNORE INTO TABLE prob_status CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (probstatusid, description);

CREATE TABLE IF NOT EXISTS quant_unit (
  quantunitid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (quantunitid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/QuantUnit.txt' IGNORE INTO TABLE quant_unit CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (quantunitid, description);

CREATE TABLE IF NOT EXISTS ref_mode (
  refmodeid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (refmodeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/RefMode.txt' IGNORE INTO TABLE ref_mode CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (refmodeid, description);

CREATE TABLE IF NOT EXISTS ref_service_type (
  refservicetypeid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (refservicetypeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/RefServiceType.txt' IGNORE INTO TABLE ref_service_type CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (refservicetypeid, description);

CREATE TABLE IF NOT EXISTS ref_urgency (
  refurgencyid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (refurgencyid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/RefUrgency.txt' IGNORE INTO TABLE ref_urgency CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (refurgencyid, description);

CREATE TABLE IF NOT EXISTS region (
  regionid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (regionid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/Region.txt' IGNORE INTO TABLE region CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (regionid, description);

CREATE TABLE IF NOT EXISTS SIGN(
  signid TINYINT UNSIGNED NOT NULL,
  description VARCHAR(255) NOT NULL,
  PRIMARY KEY (signid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/Sign.txt' IGNORE INTO TABLE sign CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (signid, description);

CREATE TABLE IF NOT EXISTS vision_to_emis_migrators (
  gold_pracid MEDIUMINT,
  gold_lcddate DATE,
  emis_pracid MEDIUMINT,
  emis_joindate DATE,
  emis_fdcdate DATE
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/VisionToEmisMigrators.txt' INTO TABLE vision_to_emis_migrators CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (gold_pracid, @gold_lcddate, emis_pracid, @emis_joindate, @emis_fdcdate)
SET
  gold_lcddate = STR_TO_DATE(NULLIF(@gold_lcddate, ''), '%d/%m/%Y'),
  emis_joindate = STR_TO_DATE(NULLIF(@emis_joindate, ''), '%d/%m/%Y'),
  emis_fdcdate = STR_TO_DATE(NULLIF(@emis_fdcdate, ''), '%d/%m/%Y');

DROP TEMPORARY TABLE lookup_migrators;

CREATE TABLE IF NOT EXISTS cprdaurummedical (
  medcodeid BIGINT UNSIGNED NOT NULL,
  observations INT UNSIGNED NOT NULL,
  originalreadcode VARCHAR(32) NOT NULL,
  cleansedreadcode VARCHAR(32),
  term VARCHAR(255) NOT NULL,
  snomedctconceptid BIGINT UNSIGNED NOT NULL,
  snomedctdescriptionid BIGINT UNSIGNED NOT NULL,
  databaserelease VARCHAR(32),
  emiscodecategoryid TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (medcodeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/202409_EMISMedicalDictionary.txt' IGNORE INTO TABLE cprdaurummedical CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (
  medcodeid,
  observations,
  originalreadcode,
  @cleansedreadcode,
  term,
  snomedctconceptid,
  snomedctdescriptionid,
  @databaserelease,
  emiscodecategoryid
)
SET
  cleansedreadcode = NULLIF(@cleansedreadcode, ''),
  databaserelease = NULLIF(@databaserelease, '');

CREATE TABLE IF NOT EXISTS cprdaurumproduct (
  prodcodeid BIGINT UNSIGNED NOT NULL,
  dmdid BIGINT UNSIGNED,
  termfromemis VARCHAR(255) NOT NULL,
  productname VARCHAR(255),
  formulation VARCHAR(255),
  routeofadministration VARCHAR(255),
  drugsubstancename TEXT,
  substancestrength TEXT,
  bnfchapter VARCHAR(32),
  drugissues INT UNSIGNED NOT NULL,
  PRIMARY KEY (prodcodeid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/202409_EMISProductDictionary.txt' IGNORE INTO TABLE cprdaurumproduct CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (
  prodcodeid,
  @dmdid,
  termfromemis,
  @productname,
  @formulation,
  @routeofadministration,
  @drugsubstancename,
  @substancestrength,
  @bnfchapter,
  drugissues
)
SET
  dmdid = NULLIF(@dmdid, ''),
  productname = NULLIF(@productname, ''),
  formulation = NULLIF(@formulation, ''),
  routeofadministration = NULLIF(@routeofadministration, ''),
  drugsubstancename = NULLIF(@drugsubstancename, ''),
  substancestrength = NULLIF(@substancestrength, ''),
  bnfchapter = NULLIF(@bnfchapter, '');

CREATE TABLE IF NOT EXISTS common_dosages (
  dosageid VARCHAR(65) NOT NULL,
  dosage_text TEXT NOT NULL,
  daily_dose VARCHAR(32) NOT NULL,
  dose_number VARCHAR(32) NOT NULL,
  dose_unit VARCHAR(32),
  dose_frequency VARCHAR(32) NOT NULL,
  dose_interval VARCHAR(32) NOT NULL,
  choice_of_dose VARCHAR(32) NOT NULL,
  dose_max_average VARCHAR(32) NOT NULL,
  change_dose VARCHAR(32) NOT NULL,
  dose_duration VARCHAR(32) NOT NULL,
  PRIMARY KEY (dosageid)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

LOAD DATA INFILE '{{DATA_ROOT}}/Aurum_SEP2024/202409_Lookups_CPRDAurum/common_dosages.txt' IGNORE INTO TABLE common_dosages CHARACTER SET utf8mb4 FIELDS TERMINATED BY '\t' ESCAPED BY '' LINES TERMINATED BY '\r\n' IGNORE 1 LINES (
  dosageid,
  dosage_text,
  daily_dose,
  dose_number,
  @dose_unit,
  dose_frequency,
  dose_interval,
  choice_of_dose,
  dose_max_average,
  change_dose,
  dose_duration
)
SET
  dose_unit = NULLIF(@dose_unit, '');
