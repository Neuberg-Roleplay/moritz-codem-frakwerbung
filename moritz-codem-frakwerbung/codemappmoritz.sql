CREATE TABLE IF NOT EXISTS `moritz_frakwerbung_posts` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `job` VARCHAR(60) NOT NULL,
  `label` VARCHAR(120) NOT NULL,
  `image` VARCHAR(255) NULL,
  `message` VARCHAR(300) NOT NULL,
  `author_identifier` VARCHAR(100) NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX (`created_at`),
  INDEX (`job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
