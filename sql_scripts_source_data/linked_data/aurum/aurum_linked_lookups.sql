USE aurum_linked;

CREATE TABLE aurum_linked.ethinic_6 (ethnic_6 TINYINT UNSIGNED PRIMARY KEY, ethnicity VARCHAR(50) NOT NULL);

INSERT INTO
  aurum_linked.ethinic_6 (ethnic_6, ethnicity)
VALUES
  (1, 'Asian'),
  (2, 'Black'),
  (3, 'Mixed/Multiple'),
  (4, 'White'),
  (5, 'Other'),
  (6, 'Unknown');