-- toastfm_core Database Schema
-- Run this SQL to set up the database tables

CREATE TABLE IF NOT EXISTS `toastfm_characters` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `license` varchar(255) NOT NULL,
    `name` varchar(255) DEFAULT NULL,
    `firstname` varchar(50) DEFAULT 'Unknown',
    `lastname` varchar(50) DEFAULT 'Unknown',
    `birthdate` varchar(20) DEFAULT '2000-01-01',
    `gender` int(11) DEFAULT 0,
    `nationality` varchar(50) DEFAULT 'American',
    `phone` varchar(20) DEFAULT NULL,
    `cash` int(11) DEFAULT 0,
    `bank` int(11) DEFAULT 0,
    `crypto` int(11) DEFAULT 0,
    `job` varchar(50) DEFAULT 'unemployed',
    `job_grade_level` int(11) DEFAULT 0,
    `job_onduty` tinyint(1) DEFAULT 0,
    `gang` varchar(50) DEFAULT 'none',
    `gang_grade_level` int(11) DEFAULT 0,
    `x` float DEFAULT -1035.71,
    `y` float DEFAULT -2731.87,
    `z` float DEFAULT 12.86,
    `heading` float DEFAULT 0.0,
    `bloodtype` varchar(5) DEFAULT 'A+',
    `created_at` timestamp DEFAULT CURRENT_TIMESTAMP,
    `updated_at` timestamp DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `citizenid` (`citizenid`),
    KEY `license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_jobs` (
    `name` varchar(50) NOT NULL,
    `label` varchar(50) NOT NULL,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_job_grades` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `job_name` varchar(50) NOT NULL,
    `level` int(11) NOT NULL,
    `name` varchar(50) NOT NULL,
    `payment` int(11) DEFAULT 0,
    `isboss` tinyint(1) DEFAULT 0,
    PRIMARY KEY (`id`),
    KEY `job_name` (`job_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_gangs` (
    `name` varchar(50) NOT NULL,
    `label` varchar(50) NOT NULL,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_gang_grades` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `gang_name` varchar(50) NOT NULL,
    `level` int(11) NOT NULL,
    `name` varchar(50) NOT NULL,
    `isboss` tinyint(1) DEFAULT 0,
    PRIMARY KEY (`id`),
    KEY `gang_name` (`gang_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_items` (
    `name` varchar(50) NOT NULL,
    `label` varchar(50) NOT NULL,
    `weight` int(11) DEFAULT 1,
    `stack` tinyint(1) DEFAULT 1,
    `description` varchar(255) DEFAULT '',
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Default jobs
INSERT IGNORE INTO `toastfm_jobs` (`name`, `label`) VALUES
    ('unemployed', 'Unemployed'),
    ('police', 'Law Enforcement'),
    ('ambulance', 'EMS'),
    ('mechanic', 'Mechanic'),
    ('taxi', 'Taxi Driver');

INSERT IGNORE INTO `toastfm_job_grades` (`job_name`, `level`, `name`, `payment`, `isboss`) VALUES
    ('unemployed', 0, 'unemployed', 0, 0),
    ('police', 0, 'cadet', 50, 0),
    ('police', 1, 'officer', 100, 0),
    ('police', 2, 'sergeant', 150, 0),
    ('police', 3, 'lieutenant', 200, 0),
    ('police', 4, 'chief', 250, 1),
    ('ambulance', 0, 'emt', 50, 0),
    ('ambulance', 1, 'paramedic', 100, 0),
    ('ambulance', 2, 'doctor', 150, 0),
    ('ambulance', 3, 'chief', 200, 1),
    ('mechanic', 0, 'trainee', 30, 0),
    ('mechanic', 1, 'mechanic', 60, 0),
    ('mechanic', 2, 'senior', 90, 0),
    ('mechanic', 3, 'boss', 120, 1),
    ('taxi', 0, 'driver', 40, 0),
    ('taxi', 1, 'senior', 60, 0),
    ('taxi', 2, 'boss', 80, 1);

INSERT IGNORE INTO `toastfm_gangs` (`name`, `label`) VALUES
    ('none', 'No Gang'),
    ('ballas', 'Ballas'),
    ('families', 'Families'),
    ('vagos', 'Vagos'),
    ('lostmc', 'Lost MC');

INSERT IGNORE INTO `toastfm_gang_grades` (`gang_name`, `level`, `name`, `isboss`) VALUES
    ('none', 0, 'none', 0),
    ('ballas', 0, 'member', 0),
    ('ballas', 1, 'enforcer', 0),
    ('ballas', 2, 'shotcaller', 0),
    ('ballas', 3, 'leader', 1),
    ('families', 0, 'member', 0),
    ('families', 1, 'enforcer', 0),
    ('families', 2, 'shotcaller', 0),
    ('families', 3, 'leader', 1),
    ('vagos', 0, 'member', 0),
    ('vagos', 1, 'enforcer', 0),
    ('vagos', 2, 'shotcaller', 0),
    ('vagos', 3, 'leader', 1),
    ('lostmc', 0, 'member', 0),
    ('lostmc', 1, 'enforcer', 0),
    ('lostmc', 2, 'shotcaller', 0),
    ('lostmc', 3, 'leader', 1);

-- Default items
INSERT IGNORE INTO `toastfm_items` (`name`, `label`, `weight`, `stack`, `description`) VALUES
    ('water', 'Water', 1, 1, 'A bottle of clean water'),
    ('bread', 'Bread', 1, 1, 'A loaf of bread'),
    ('phone', 'Phone', 1, 0, 'A mobile phone');

-- Banking tables
CREATE TABLE IF NOT EXISTS `toastfm_banking_transactions` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `type` varchar(50) NOT NULL,
    `amount` int(11) NOT NULL DEFAULT 0,
    `description` text,
    `date` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_banking_savings` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `balance` int(11) NOT NULL DEFAULT 0,
    `status` varchar(20) NOT NULL DEFAULT 'active',
    PRIMARY KEY (`id`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_banking_pins` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `pin` varchar(4) NOT NULL,
    PRIMARY KEY (`id`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_housing` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) DEFAULT NULL,
    `owned` tinyint(1) DEFAULT 0,
    `price` int(11) DEFAULT 50000,
    `label` varchar(100) DEFAULT 'House',
    `coords` varchar(100) DEFAULT '{}',
    PRIMARY KEY (`id`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_housing_keys` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `house_id` int(11) NOT NULL,
    `citizenid` varchar(50) NOT NULL,
    PRIMARY KEY (`id`),
    KEY `house_id` (`house_id`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_vehicles` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `plate` varchar(12) NOT NULL,
    `model` varchar(60) NOT NULL,
    `garage` varchar(60) DEFAULT 'A',
    `stored` tinyint(1) DEFAULT 1,
    `props` text,
    `fuel` int(11) DEFAULT 100,
    PRIMARY KEY (`id`),
    UNIQUE KEY `plate` (`plate`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_phone_contacts` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `contact_citizenid` varchar(50) NOT NULL,
    `name` varchar(60) NOT NULL,
    `number` varchar(20) DEFAULT NULL,
    PRIMARY KEY (`id`),
    KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `toastfm_phone_messages` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `sender` varchar(50) NOT NULL,
    `receiver` varchar(50) NOT NULL,
    `message` text NOT NULL,
    `date` timestamp DEFAULT CURRENT_TIMESTAMP,
    `read` tinyint(1) DEFAULT 0,
    PRIMARY KEY (`id`),
    KEY `sender` (`sender`),
    KEY `receiver` (`receiver`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
