-- Journal d'audit des achats de la boutique premium (Kubi).
-- Importé par scripts/install-resources.sh (SQL des ressources [custom]).
-- Idempotent : CREATE TABLE IF NOT EXISTS.
CREATE TABLE IF NOT EXISTS `ubuntu_premium_purchases` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(50) DEFAULT NULL,
  `item_id` varchar(64) DEFAULT NULL,
  `item_label` varchar(128) DEFAULT NULL,
  `cost` int(11) NOT NULL DEFAULT 0,
  `purchased_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
