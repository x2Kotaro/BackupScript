<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store, no-cache, must-revalidate');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// The site now fronts this endpoint over HTTPS (/api/whitelist/check) against
// the same database, and the loader calls that first. This file stays as the
// fallback for loaders pinned to the raw IP, so its JSON must keep matching the
// route's: the Luau loader branches on the exact `error` strings.

$DB_HOST = getenv('DB_HOST') ?: '127.0.0.1';
$DB_PORT = (int)(getenv('DB_PORT') ?: 3306);
$DB_USER = getenv('DB_USER') ?: 'root';
$DB_PASS = getenv('DB_PASS') ?: 'Deep1432';
$DB_NAME = getenv('DB_NAME') ?: 'valkyriehub';

function out(array $arr, int $code = 200): void {
    http_response_code($code);
    echo json_encode($arr, JSON_UNESCAPED_UNICODE);
    exit;
}

/**
 * Undoes percent-encoding that survived the decode PHP already did filling $_GET.
 *
 * Several executors re-encode the URL their request() is handed, so a key the
 * loader escaped once arrives escaped twice: `LA7F-3TI2` leaves as `LA7F%2D3TI2`
 * and lands here as `LA7F%252D3TI2`, which matches no row and looks to the
 * player like a bad key. None of these fields can hold a literal `%`, so
 * decoding until it stops changing is safe.
 */
function undoDoubleEncoding(string $value): string {
    for ($pass = 0; $pass < 3 && preg_match('/%[0-9A-Fa-f]{2}/', $value); $pass++) {
        $decoded = rawurldecode($value);
        if ($decoded === $value) break;
        $value = $decoded;
    }
    return trim($value);
}

/**
 * Keys pasted through executor editors arrive with invisible passengers: a BOM,
 * zero-width spaces, or hyphens autocorrected into en/em dashes. On screen they
 * look identical to a good key, so rejecting one looks like the key is wrong.
 */
function cleanToken(string $value): string {
    $value = str_replace("\xEF\xBB\xBF", '', $value);                       // BOM
    $value = preg_replace('/[\x{200B}\x{200C}\x{200D}]/u', '', $value) ?? $value;
    $value = preg_replace('/[\x{2010}-\x{2015}]/u', '-', $value) ?? $value; // dashes
    $value = str_replace(['"', "'"], '', $value);
    $value = preg_replace('/\s+/u', '', $value) ?? $value;
    return $value;
}

/**
 * Folds the glyph pairs players get wrong when they retype a token by hand.
 * Tokens generated before the alphabet was cleaned up mix O with 0 and I with 1,
 * and the two are indistinguishable in the Discord embed's font.
 */
function canonicalToken(string $token): string {
    return str_replace(['O', 'I'], ['0', '1'], strtoupper($token));
}

// Requests may arrive as a query string, a form POST, or a JSON body.
$input = $_GET;
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'POST') {
    $raw = file_get_contents('php://input');
    $json = $raw !== '' && $raw !== false ? json_decode($raw, true) : null;
    $input = array_merge($input, $_POST, is_array($json) ? $json : []);
}

function param(array $input, string ...$names): string {
    foreach ($names as $name) {
        if (isset($input[$name]) && is_scalar($input[$name])) {
            $value = trim((string)$input[$name]);
            if ($value !== '') return undoDoubleEncoding($value);
        }
    }
    return '';
}

$token   = cleanToken(param($input, 'token', 'key'));
$mapName = param($input, 'map', 'map_name');
$placeId = (int)param($input, 'place_id', 'placeId');
$hwid    = substr(param($input, 'hwid'), 0, 255);

if ($token === '') {
    out(['valid' => false, 'error' => 'Key Not Found'], 400);
}

// The Luau checker resolves PlaceId -> map name and sends `map`.
// A request with neither `map` nor `place_id` must never pass: without a map
// there is nothing to authorise against.
if ($mapName === '' && $placeId <= 0) {
    out(['valid' => false, 'error' => 'No Permission'], 400);
}

$mysqli = @new mysqli($DB_HOST, $DB_USER, $DB_PASS, $DB_NAME, $DB_PORT);
if ($mysqli->connect_errno) {
    out(['valid' => false, 'error' => 'DB connection failed'], 500);
}
$mysqli->set_charset('utf8mb4');

$stmt = $mysqli->prepare(
    "SELECT token, discord_id, discord_name, hwid
     FROM whitelist_tokens WHERE token = ? AND is_active = 1"
);
$stmt->bind_param('s', $token);
$stmt->execute();
$user = $stmt->get_result()->fetch_assoc();
$stmt->close();

// Exact match missed: retry with the glyphs folded, and accept it only when it
// lands on exactly one row -- two tokens differing solely by O/0 would otherwise
// hand one player the other's licence.
if (!$user) {
    $canonical = canonicalToken($token);
    if ($canonical !== $token) {
        $stmt = $mysqli->prepare(
            "SELECT token, discord_id, discord_name, hwid
             FROM whitelist_tokens
             WHERE is_active = 1
               AND REPLACE(REPLACE(UPPER(token), 'O', '0'), 'I', '1') = ?
             LIMIT 2"
        );
        $stmt->bind_param('s', $canonical);
        $stmt->execute();
        $rows = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();
        if (count($rows) === 1) {
            $user = $rows[0];
            error_log("[check.php] token matched after glyph folding: sent={$token}");
        }
    }
}

if (!$user) {
    out(['valid' => false, 'error' => 'Invalid Key'], 404);
}
$discordId = (int)$user['discord_id'];
$storedToken = $user['token'];

// Back-compat: older loaders still send place_id instead of map.
// place_id is a BIGINT and current Roblox ids run past 2^32, so it is bound as
// a string rather than trusting an int bind to stay 64-bit.
if ($mapName === '' && $placeId > 0) {
    $placeParam = (string)$placeId;
    $stmt = $mysqli->prepare("SELECT map_name FROM maps WHERE place_id = ? LIMIT 1");
    $stmt->bind_param('s', $placeParam);
    $stmt->execute();
    $row = $stmt->get_result()->fetch_assoc();
    $stmt->close();
    if ($row) $mapName = $row['map_name'];
}

// An unknown place / map name is a rejection, not a free pass.
if ($mapName === '') {
    out(['valid' => false, 'error' => 'No Permission'], 403);
}

// Premium ("*") unlocks every map while it is active; otherwise the user must
// own this exact map. Ordering puts the exact map first, so the reported
// expires_at belongs to the grant that actually covers this map.
$stmt = $mysqli->prepare(
    "SELECT map_name, expires_at FROM whitelist_permissions
     WHERE discord_id = ? AND map_name IN ('*', ?)
       AND (expires_at IS NULL OR expires_at > NOW())
     ORDER BY (map_name = '*') ASC LIMIT 1"
);
$stmt->bind_param('is', $discordId, $mapName);
$stmt->execute();
$perm = $stmt->get_result()->fetch_assoc();
$stmt->close();

if (!$perm) {
    out(['valid' => false, 'error' => 'No Permission'], 403);
}

// First run on a machine claims the HWID; after that it is pinned. The claim is
// conditional in SQL, so two machines starting at the same moment cannot each
// overwrite the other's id and both walk away believing they own the key.
$storedHwid = $user['hwid'] ?? null;
if ($hwid !== '') {
    if ($storedHwid === null || $storedHwid === '') {
        $stmt = $mysqli->prepare(
            "UPDATE whitelist_tokens SET hwid = ?
             WHERE token = ? AND is_active = 1 AND (hwid IS NULL OR hwid = '')"
        );
        $stmt->bind_param('ss', $hwid, $storedToken);
        $stmt->execute();
        $claimed = $stmt->affected_rows;
        $stmt->close();

        if ($claimed === 0) {
            $stmt = $mysqli->prepare("SELECT hwid FROM whitelist_tokens WHERE token = ? AND is_active = 1");
            $stmt->bind_param('s', $storedToken);
            $stmt->execute();
            $fresh = $stmt->get_result()->fetch_assoc();
            $stmt->close();
            if (!$fresh || !hash_equals((string)$fresh['hwid'], $hwid)) {
                out(['valid' => false, 'error' => 'Invalid HWID'], 403);
            }
        }
    } elseif (!hash_equals($storedHwid, $hwid)) {
        out(['valid' => false, 'error' => 'Invalid HWID'], 403);
    }
}

out([
    'valid'        => true,
    'discord_id'   => (string)$discordId,
    'discord_name' => $user['discord_name'],
    'map_name'     => $mapName,
    'premium'      => $perm['map_name'] === '*',
    'expires_at'   => $perm['expires_at'],
]);
