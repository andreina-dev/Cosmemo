<?php
declare(strict_types=1);
/**
 * API de la competencia de Cosmemo.
 * Se llama con POST y JSON: {"action": "register" | "start" | "finish" | "ranking" | "code" | "recover" | "save" | "delete", ...}
 * La semana empieza el lunes a las 00:00 UTC.
 */

// Segundos mínimos para terminar cada juego: menos que esto es imposible jugando de verdad
const MIN_SECONDS = ['order_game' => 7, 'size_game' => 7, 'memory_game' => 18, 'moons_game' => 11];
const MAX_SECONDS = 3 * 3600;
const POINTS_PER_STAR = 10;
const MAX_PLAYS_PER_DAY = 30;
const MAX_SIGNUPS_PER_DAY = 10;
const MAX_RECOVERS_PER_DAY = 20;
const TOP = 20;
const BAD_WORDS = [
    'puta', 'puto', 'mierda', 'verga', 'pene', 'vagina', 'coño', 'marica', 'maricon', 'pendej', 'cabron',
    'culo', 'joder', 'zorra', 'perra', 'violador', 'nazi', 'hitler', 'fuck', 'shit', 'bitch', 'cunt', 'dick',
    'cock', 'pussy', 'nigg', 'fag', 'whore', 'slut', 'rape', 'porn', 'sex', 'admin', 'cosmemo',
];

date_default_timezone_set('UTC');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

function out(array $data, int $code = 200): never
{
    http_response_code($code);
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

function fail(string $error, int $code = 400): never
{
    out(['ok' => false, 'error' => $error], $code);
}

function nick_ok(string $nick): bool
{
    if (!preg_match('/^[\p{Latin}0-9_]{3,12}$/u', $nick) || preg_match('/[0-9]{7,}/', $nick)) {
        return false;
    }
    // Quita trucos comunes (4 por a, 0 por o...) antes de buscar groserías
    $plain = strtr(mb_strtolower($nick), ['4' => 'a', '3' => 'e', '1' => 'i', '0' => 'o', '5' => 's', '_' => '',
        'á' => 'a', 'é' => 'e', 'í' => 'i', 'ó' => 'o', 'ú' => 'u']);
    foreach (BAD_WORDS as $w) {
        if (str_contains($plain, $w)) {
            return false;
        }
    }
    return true;
}

function player(PDO $db, array $in): array
{
    $token = $in['token'] ?? null;
    if (!is_string($token) || !preg_match('/^[a-f0-9]{64}$/', $token)) {
        fail('auth', 401);
    }
    $q = $db->prepare('SELECT id, nick, streak FROM players WHERE token_hash = ?');
    $q->execute([hash('sha256', $token)]);
    return $q->fetch() ?: fail('auth', 401);
}

function week_start(): string
{
    return date('Y-m-d', strtotime('monday this week'));
}

function register(PDO $db, array $in, string $salt): never
{
    $nick = is_string($in['nick'] ?? null) ? trim($in['nick']) : '';
    if (!nick_ok($nick)) {
        fail('nick_invalid');
    }
    $q = $db->prepare('SELECT 1 FROM players WHERE nick = ?');
    $q->execute([$nick]);
    if ($q->fetch()) {
        fail('nick_taken', 409);
    }
    $day = date('Y-m-d');
    $ip = hash_hmac('sha256', $day . ($_SERVER['REMOTE_ADDR'] ?? ''), $salt);
    $db->prepare('DELETE FROM signups WHERE day < ?')->execute([$day]);
    $db->prepare('INSERT INTO signups (day, ip_hash) VALUES (?, ?) ON DUPLICATE KEY UPDATE n = n + 1')->execute([$day, $ip]);
    $q = $db->prepare('SELECT n FROM signups WHERE day = ? AND ip_hash = ?');
    $q->execute([$day, $ip]);
    if ((int) $q->fetchColumn() > MAX_SIGNUPS_PER_DAY) {
        fail('too_many', 429);
    }
    $token = bin2hex(random_bytes(32));
    try {
        $db->prepare('INSERT INTO players (nick, token_hash, created_at) VALUES (?, ?, ?)')
            ->execute([$nick, hash('sha256', $token), date('Y-m-d H:i:s')]);
    } catch (PDOException $e) {
        if (($e->errorInfo[1] ?? 0) === 1062) {
            fail('nick_taken', 409);
        }
        throw $e;
    }
    $code = new_code($db, (int) $db->lastInsertId(), $salt);
    out(['ok' => true, 'nick' => $nick, 'token' => $token, 'code' => $code]);
}

/** Da un boleto de un solo uso. Pedir otro anula el anterior: una partida a la vez. */
function start(PDO $db, array $in): never
{
    $p = player($db, $in);
    $game = $in['game'] ?? null;
    if (!is_string($game) || !isset(MIN_SECONDS[$game])) {
        fail('bad_game');
    }
    $ticket = bin2hex(random_bytes(16));
    $db->prepare('DELETE FROM plays WHERE player_id = ?')->execute([$p['id']]);
    $db->prepare('INSERT INTO plays (ticket, player_id, game, started_at) VALUES (?, ?, ?, ?)')
        ->execute([$ticket, $p['id'], $game, time()]);
    out(['ok' => true, 'ticket' => $ticket]);
}

/** Cobra el boleto. El tiempo se mide con el reloj del servidor. */
function finish(PDO $db, array $in): never
{
    $p = player($db, $in);
    $ticket = $in['ticket'] ?? null;
    $stars = $in['stars'] ?? null;
    if (!is_string($ticket) || !preg_match('/^[a-f0-9]{32}$/', $ticket) || !is_numeric($stars) || $stars < 1 || $stars > 3) {
        fail('bad_score');
    }
    $q = $db->prepare('SELECT game, started_at FROM plays WHERE ticket = ? AND player_id = ?');
    $q->execute([$ticket, $p['id']]);
    $play = $q->fetch();
    $del = $db->prepare('DELETE FROM plays WHERE ticket = ? AND player_id = ?');
    $del->execute([$ticket, $p['id']]);
    if (!$play || $del->rowCount() !== 1) {
        // Si el teléfono reenvía una partida que ya se cobró, responde lo mismo sin sumar otra vez
        $q = $db->prepare('SELECT points FROM scores WHERE player_id = ? AND uid = ?');
        $q->execute([$p['id'], $ticket]);
        $points = $q->fetchColumn();
        $points === false ? fail('bad_ticket') : out(['ok' => true, 'points' => (int) $points]);
    }
    $secs = time() - (int) $play['started_at'];
    if ($secs > MAX_SECONDS) {
        fail('bad_ticket');
    }
    if ($secs < MIN_SECONDS[$play['game']]) {
        $db->prepare('UPDATE players SET suspects = suspects + 1 WHERE id = ?')->execute([$p['id']]);
        fail('too_fast');
    }
    $streak = max(0, min(3650, (int) ($in['streak'] ?? 0)));
    $db->prepare('UPDATE players SET streak = ? WHERE id = ?')->execute([$streak, $p['id']]);
    $q = $db->prepare('SELECT COUNT(*) FROM scores WHERE player_id = ? AND created_at >= ?');
    $q->execute([$p['id'], date('Y-m-d 00:00:00')]);
    if ((int) $q->fetchColumn() >= MAX_PLAYS_PER_DAY) {
        fail('day_limit');
    }
    $points = (int) $stars * POINTS_PER_STAR;
    $db->prepare('INSERT IGNORE INTO scores (player_id, uid, game, points, week, created_at) VALUES (?, ?, ?, ?, ?, ?)')
        ->execute([$p['id'], $ticket, $play['game'], $points, week_start(), date('Y-m-d H:i:s')]);
    out(['ok' => true, 'points' => $points]);
}

function ranking(PDO $db, array $in): never
{
    $p = player($db, $in);
    $week = week_start();
    $q = $db->prepare('SELECT p.id, p.nick, p.streak, SUM(s.points) AS points FROM scores s
        JOIN players p ON p.id = s.player_id WHERE s.week = ? AND (p.hidden = 0 OR p.id = ?)
        GROUP BY p.id, p.nick, p.streak ORDER BY points DESC, MAX(s.id) ASC LIMIT ' . TOP);
    $q->execute([$week, $p['id']]);
    $top = [];
    $rank = 0;
    foreach ($q->fetchAll() as $i => $r) {
        $me = (int) $r['id'] === (int) $p['id'];
        $rank = $me ? $i + 1 : $rank;
        $top[] = ['nick' => $r['nick'], 'points' => (int) $r['points'], 'streak' => (int) $r['streak'], 'me' => $me];
    }
    $q = $db->prepare('SELECT COALESCE(SUM(points), 0) FROM scores WHERE week = ? AND player_id = ?');
    $q->execute([$week, $p['id']]);
    $points = (int) $q->fetchColumn();
    if ($rank === 0 && $points > 0) {
        $q = $db->prepare('SELECT COUNT(*) FROM (SELECT player_id FROM scores WHERE week = ?
            GROUP BY player_id HAVING SUM(points) > ?) t');
        $q->execute([$week, $points]);
        $rank = (int) $q->fetchColumn() + 1;
    }
    out(['ok' => true, 'top' => $top, 'me' => ['nick' => $p['nick'], 'points' => $points, 'rank' => $rank],
        'ends_in' => strtotime($week . ' +7 days') - time()]);
}

/** Código para recuperar la cuenta en otro teléfono. Aquí solo se guarda su huella. */
function new_code(PDO $db, int $id, string $salt): string
{
    $abc = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';   // sin 0/O ni 1/I/L, que se confunden
    $code = '';
    for ($i = 0; $i < 12; $i++) {
        $code .= $abc[random_int(0, strlen($abc) - 1)];
    }
    $db->prepare('UPDATE players SET code_hash = ? WHERE id = ?')->execute([hash_hmac('sha256', $code, $salt), $id]);
    return implode('-', str_split($code, 4));
}

function code(PDO $db, array $in, string $salt): never
{
    $p = player($db, $in);
    out(['ok' => true, 'code' => new_code($db, (int) $p['id'], $salt)]);
}

/** Cambia el código por una llave nueva. El teléfono anterior queda desconectado. */
function recover(PDO $db, array $in, string $salt): never
{
    $code = is_string($in['code'] ?? null) ? preg_replace('/[^A-Z0-9]/', '', strtoupper($in['code'])) : '';
    $day = date('Y-m-d');
    $ip = hash_hmac('sha256', 'recover' . $day . ($_SERVER['REMOTE_ADDR'] ?? ''), $salt);
    $db->prepare('INSERT INTO signups (day, ip_hash) VALUES (?, ?) ON DUPLICATE KEY UPDATE n = n + 1')->execute([$day, $ip]);
    $q = $db->prepare('SELECT n FROM signups WHERE day = ? AND ip_hash = ?');
    $q->execute([$day, $ip]);
    if ((int) $q->fetchColumn() > MAX_RECOVERS_PER_DAY) {
        fail('too_many', 429);
    }
    $q = $db->prepare('SELECT id, nick, progress FROM players WHERE code_hash = ?');
    $q->execute([hash_hmac('sha256', $code, $salt)]);
    $p = strlen($code) === 12 ? $q->fetch() : false;
    if (!$p) {
        fail('bad_code');
    }
    $token = bin2hex(random_bytes(32));
    $db->prepare('UPDATE players SET token_hash = ? WHERE id = ?')->execute([hash('sha256', $token), $p['id']]);
    out(['ok' => true, 'nick' => $p['nick'], 'token' => $token, 'progress' => json_decode($p['progress'] ?? 'null', true)]);
}

/** Copia de los récords, la llama y la biblioteca, para devolverlos al recuperar la cuenta. */
function save(PDO $db, array $in): never
{
    $p = player($db, $in);
    $data = is_array($in['progress'] ?? null) ? $in['progress'] : [];
    $num = fn($v, $max) => is_numeric($v) ? max(0, min($max, $v + 0)) : 0;
    $clean = ['records' => new stdClass(), 'streak' => []];
    foreach (array_keys(MIN_SECONDS) as $game) {
        $r = $data['records'][$game] ?? null;
        if (is_array($r)) {
            $clean['records']->$game = ['stars' => (int) $num($r['stars'] ?? 0, 3), 'time' => $num($r['time'] ?? 0, 86400)];
        }
    }
    foreach (['days' => 3650, 'last_day' => 100000, 'best' => 3650] as $k => $max) {
        $clean['streak'][$k] = (int) $num($data['streak'][$k] ?? 0, $max);
    }
    $lib = is_array($data['library'] ?? null) ? $data['library'] : [];
    $lib = array_filter($lib, fn($id) => is_string($id) && preg_match('/^\p{L}{1,12}:[\p{L}0-9]{1,12}$/u', $id));
    $clean['library'] = array_slice(array_values(array_unique($lib)), 0, 100);
    $db->prepare('UPDATE players SET progress = ? WHERE id = ?')->execute([json_encode($clean), $p['id']]);
    out(['ok' => true]);
}

function delete_player(PDO $db, array $in): never
{
    $p = player($db, $in);
    $db->prepare('DELETE FROM players WHERE id = ?')->execute([$p['id']]);
    out(['ok' => true]);
}

try {
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
        out(['ok' => true, 'name' => 'Cosmemo API']);
    }
    $raw = file_get_contents('php://input', false, null, 0, 4096);
    $in = json_decode((string) $raw, true);
    if (!is_array($in)) {
        fail('bad_json');
    }
    $cfg = require (getenv('COSMEMO_CONFIG') ?: dirname(__DIR__) . '/cosmemo-config.php');
    $db = new PDO($cfg['dsn'], $cfg['user'], $cfg['pass'], [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
    match ($in['action'] ?? null) {
        'register' => register($db, $in, $cfg['salt']),
        'start' => start($db, $in),
        'finish' => finish($db, $in),
        'ranking' => ranking($db, $in),
        'code' => code($db, $in, $cfg['salt']),
        'recover' => recover($db, $in, $cfg['salt']),
        'save' => save($db, $in),
        'delete' => delete_player($db, $in),
        default => fail('bad_action'),
    };
} catch (Throwable $e) {
    // Si faltan tablas o columnas, las crea. La siguiente llamada ya funciona.
    $schema = dirname(__DIR__) . '/schema.sql';
    if (isset($db) && in_array($e->getCode(), ['42S02', '42S22'], true) && is_file($schema)) {
        $sql = preg_replace('/^--.*$/m', '', (string) file_get_contents($schema));
        foreach (array_filter(array_map('trim', explode(';', $sql))) as $stmt) {
            $db->exec($stmt);
        }
        fail('installed', 503);
    }
    error_log('Cosmemo API: ' . $e->getMessage());
    fail('server', 500);
}
