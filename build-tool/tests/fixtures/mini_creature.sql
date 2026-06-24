CREATE TABLE `creature_questrelation` (
  `id` mediumint NOT NULL DEFAULT '0',
  `quest` mediumint NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`,`quest`)
) ENGINE=InnoDB;
INSERT INTO `creature_questrelation` VALUES (777,13),(888,15);

CREATE TABLE `creature_template` (
  `entry` mediumint NOT NULL DEFAULT '0',
  `name` char(100) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB;
INSERT INTO `creature_template` VALUES (777,'Quest Giver Bob'),(888,'Trainer Sue');

CREATE TABLE `locales_creature` (
  `entry` mediumint NOT NULL DEFAULT '0',
  `name_loc3` char(100) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB;
INSERT INTO `locales_creature` VALUES (777,'Questgeber Bob');

CREATE TABLE `creature` (
  `guid` int NOT NULL DEFAULT '0',
  `id` mediumint NOT NULL DEFAULT '0',
  `map` smallint NOT NULL DEFAULT '0',
  `position_x` float NOT NULL DEFAULT '0',
  `position_y` float NOT NULL DEFAULT '0',
  `position_z` float NOT NULL DEFAULT '0',
  PRIMARY KEY (`guid`)
) ENGINE=InnoDB;
INSERT INTO `creature` VALUES (1,777,0,50.0,25.0,0),(2,888,1,10.0,10.0,0);
