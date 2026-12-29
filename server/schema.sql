-- Base de datos de la competencia de Cosmemo. Solo guarda apodo, puntos y racha.
CREATE TABLE IF NOT EXISTS players (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nick VARCHAR(12) NOT NULL,
    token_hash CHAR(64) CHARACTER SET ascii NOT NULL,
    streak SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    suspects SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    hidden TINYINT(1) NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL,
    UNIQUE KEY uq_nick (nick),
    UNIQUE KEY uq_token (token_hash)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS scores (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    player_id INT UNSIGNED NOT NULL,
    uid CHAR(32) CHARACTER SET ascii NOT NULL,
    game VARCHAR(20) NOT NULL,
    points SMALLINT UNSIGNED NOT NULL,
    week DATE NOT NULL,
    created_at DATETIME NOT NULL,
    UNIQUE KEY uq_play (player_id, uid),
    KEY ix_week (week, player_id),
    KEY ix_day (player_id, created_at),
    CONSTRAINT fk_player FOREIGN KEY (player_id) REFERENCES players (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Boletos: el servidor da uno al empezar cada partida. Sin boleto no hay puntos.
CREATE TABLE IF NOT EXISTS plays (
    ticket CHAR(32) CHARACTER SET ascii NOT NULL PRIMARY KEY,
    player_id INT UNSIGNED NOT NULL,
    game VARCHAR(20) NOT NULL,
    started_at INT UNSIGNED NOT NULL,
    KEY ix_player (player_id),
    CONSTRAINT fk_play_player FOREIGN KEY (player_id) REFERENCES players (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Para bases creadas antes de estas columnas
ALTER TABLE players ADD COLUMN IF NOT EXISTS suspects SMALLINT UNSIGNED NOT NULL DEFAULT 0;
ALTER TABLE players ADD COLUMN IF NOT EXISTS hidden TINYINT(1) NOT NULL DEFAULT 0;

-- Freno contra registros en masa. La IP se guarda cifrada y se borra al día siguiente.
CREATE TABLE IF NOT EXISTS signups (
    day DATE NOT NULL,
    ip_hash CHAR(64) CHARACTER SET ascii NOT NULL,
    n SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    PRIMARY KEY (day, ip_hash)
) ENGINE=InnoDB;
