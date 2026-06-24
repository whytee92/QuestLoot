CREATE TABLE `quest_template` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `Title` varchar(255) NOT NULL DEFAULT '',
  `MinLevel` tinyint(3) NOT NULL DEFAULT '0',
  `QuestLevel` smallint(5) NOT NULL DEFAULT '0',
  `ZoneOrSort` smallint(5) NOT NULL DEFAULT '0',
  `RequiredRaces` smallint(5) NOT NULL DEFAULT '0',
  `PrevQuestId` int(11) NOT NULL DEFAULT '0',
  `RewItemId1` int(11) NOT NULL DEFAULT '0',
  `RewItemId2` int(11) NOT NULL DEFAULT '0',
  `RewItemId3` int(11) NOT NULL DEFAULT '0',
  `RewItemId4` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId1` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId2` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId3` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId4` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId5` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId6` int(11) NOT NULL DEFAULT '0',
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `quest_template` VALUES
(13,'Boots Quest',22,23,44,77,15,4977,0,0,0,0,0,0,0,0,0),
(14,'No Reward Quest',5,5,12,0,0,0,0,0,0,0,0,0,0,0,0),
(15,'Choice Quest',20,21,10,178,0,0,0,0,0,1234,0,0,0,0,0);
