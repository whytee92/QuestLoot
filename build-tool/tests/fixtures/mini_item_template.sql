CREATE TABLE `item_template` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `class` tinyint(3) NOT NULL DEFAULT '0',
  `subclass` tinyint(3) NOT NULL DEFAULT '0',
  `name` varchar(255) NOT NULL DEFAULT '',
  `Quality` tinyint(3) NOT NULL DEFAULT '0',
  `InventoryType` tinyint(3) NOT NULL DEFAULT '0',
  `AllowableClass` mediumint(8) NOT NULL DEFAULT '-1',
  `ItemLevel` smallint(5) NOT NULL DEFAULT '0',
  `RequiredLevel` tinyint(3) NOT NULL DEFAULT '0',
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `item_template` VALUES
(4977,4,3,'Worn Mail Boots',2,8,-1,22,17),
(1234,2,7,'Short Sword',1,13,1,18,15);
