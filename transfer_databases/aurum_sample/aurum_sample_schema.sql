-- Authored by David Hippisley-Cox
-- project: transfer_databases
-- analysis plan version: NA
USE aurum_dev;

/*M!999999\- enable the sandbox mode */
-- MariaDB dump 10.19-12.3.2-MariaDB, for Win64 (AMD64)
--
-- Host: localhost    Database: aurum_dev
-- ------------------------------------------------------
-- Server version	12.3.2-MariaDB-log
/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;

/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;

/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;

/*!40101 SET NAMES utf8mb4 */;

/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;

/*!40103 SET TIME_ZONE='+00:00' */;

/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;

/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;

/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;

/*M!100616 SET @OLD_NOTE_VERBOSITY=@@NOTE_VERBOSITY, NOTE_VERBOSITY=0 */;

--
-- Table structure for table `consultation`
--
DROP TABLE IF EXISTS `consultation`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `consultation` (
  `patid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `consid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `consdate` date DEFAULT NULL,
  `enterdate` date DEFAULT NULL,
  `staffid` BIGINT(20) DEFAULT NULL,
  `conssourceid` BIGINT(20) DEFAULT NULL,
  `cprdconstype` SMALLINT(6) DEFAULT NULL,
  `consmedcodeid` BIGINT(20) DEFAULT NULL,
  KEY `idx_patid` (`patid`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `drugissue`
--
DROP TABLE IF EXISTS `drugissue`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `drugissue` (
  `patid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `issueid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `probobsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `drugrecid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `issuedate` date DEFAULT NULL,
  `enterdate` date DEFAULT NULL,
  `staffid` BIGINT(20) DEFAULT NULL,
  `prodcodeid` BIGINT(20) DEFAULT NULL,
  `dosageid` CHAR(64) DEFAULT NULL,
  `quantity` DECIMAL(9, 3) DEFAULT NULL,
  `quantunitid` TINYINT(4) DEFAULT NULL,
  `duration` BIGINT(20) DEFAULT NULL,
  `estnhscost` DECIMAL(10, 4) DEFAULT NULL,
  KEY `idx_patid` (`patid`),
  KEY `idx_prodcodeid_issuedate` (`prodcodeid`, `issuedate`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

DROP TABLE IF EXISTS `observation`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `observation` (
  `patid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `consid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `obsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `obsdate` date DEFAULT NULL,
  `enterdate` date DEFAULT NULL,
  `staffid` BIGINT(20) DEFAULT NULL,
  `parentsobsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `medcodeid` BIGINT(20) DEFAULT NULL,
  `value` DECIMAL(19, 3) DEFAULT NULL,
  `numunitid` BIGINT(20) DEFAULT NULL,
  `obstypeid` MEDIUMINT(9) DEFAULT NULL,
  `numrangelow` DECIMAL(19, 3) DEFAULT NULL,
  `numrangehigh` DECIMAL(19, 3) DEFAULT NULL,
  `probobsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  KEY `idx_patid` (`patid`),
  KEY `idx_medcodeid_obsdate` (`medcodeid`, `obsdate`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `patient`
--
DROP TABLE IF EXISTS `patient`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `patient` (
  `patid` BIGINT(20) UNSIGNED NOT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `usualgpstaffid` BIGINT(20) DEFAULT NULL,
  `gender` SMALLINT(6) DEFAULT NULL,
  `yob` SMALLINT(6) DEFAULT NULL,
  `mob` TINYINT(4) DEFAULT NULL,
  `emis_ddate` date DEFAULT NULL,
  `regstartdate` date DEFAULT NULL,
  `patienttypeid` MEDIUMINT(9) DEFAULT NULL,
  `regenddate` date DEFAULT NULL,
  `acceptable` TINYINT(1) DEFAULT NULL,
  `cprd_ddate` date DEFAULT NULL,
  PRIMARY KEY (`patid`),
  KEY `idx_patid` (`patid`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

DROP TABLE IF EXISTS `practice`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `practice` (
  `pracid` MEDIUMINT(9) NOT NULL,
  `lcd` date DEFAULT NULL,
  `uts` date DEFAULT NULL,
  `region` MEDIUMINT(9) DEFAULT NULL,
  PRIMARY KEY (`pracid`),
  KEY `idx_patid` (`pracid`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `problem`
--
DROP TABLE IF EXISTS `problem`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `problem` (
  `patid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `obsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `parentprobobsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `probenddate` date DEFAULT NULL,
  `expduration` MEDIUMINT(9) DEFAULT NULL,
  `lastrevdate` date DEFAULT NULL,
  `lastrevstaffid` VARCHAR(10) DEFAULT NULL,
  `parentprobrelid` MEDIUMINT(9) DEFAULT NULL,
  `probstatusid` MEDIUMINT(9) DEFAULT NULL,
  `signid` MEDIUMINT(9) DEFAULT NULL,
  KEY `idx_patid` (`patid`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `referral`
--
DROP TABLE IF EXISTS `referral`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `referral` (
  `patid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `obsid` BIGINT(20) UNSIGNED DEFAULT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `refsourceorgid` BIGINT(20) DEFAULT NULL,
  `reftargetorgid` BIGINT(20) DEFAULT NULL,
  `refurgencyid` TINYINT(4) DEFAULT NULL,
  `refservicetypeid` TINYINT(4) DEFAULT NULL,
  `refmodeid` TINYINT(4) DEFAULT NULL,
  KEY `idx_patid` (`patid`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `staff`
--
DROP TABLE IF EXISTS `staff`;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8mb4 */;

CREATE TABLE `staff` (
  `staffid` BIGINT(20) NOT NULL,
  `pracid` MEDIUMINT(9) DEFAULT NULL,
  `jobcatid` MEDIUMINT(9) DEFAULT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_uca1400_ai_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping events for database 'aurum_dev'
--
--
-- Dumping routines for database 'aurum_dev'
--
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;

/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;

/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;

/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;

/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

/*M!100616 SET NOTE_VERBOSITY=@OLD_NOTE_VERBOSITY */;

-- Dump completed on 2026-08-20 11:17:05
-- discard table space
SET
  SESSION foreign_key_checks = 0;

ALTER TABLE aurum_dev.consultation DISCARD TABLESPACE;

ALTER TABLE aurum_dev.drugissue DISCARD TABLESPACE;

ALTER TABLE aurum_dev.observation DISCARD TABLESPACE;

ALTER TABLE aurum_dev.patient DISCARD TABLESPACE;

ALTER TABLE aurum_dev.practice DISCARD TABLESPACE;

ALTER TABLE aurum_dev.referral DISCARD TABLESPACE;

ALTER TABLE aurum_dev.staff DISCARD TABLESPACE;

ALTER TABLE aurum_dev.problem DISCARD TABLESPACE;