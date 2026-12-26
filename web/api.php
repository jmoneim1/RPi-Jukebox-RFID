<?php
/*
* Phoniebox web API. One entry point: api.php?a=ACTION
* GET reads, POST (JSON) changes. Answers JSON.
* Commands run without a shell (arguments are passed as an array).
* PHP 7.4 compatible.
*/

define('ROOT', dirname(__DIR__));
define('SCRIPTS', ROOT . '/scripts');
define('SETTINGS', ROOT . '/settings');
define('SHARED', ROOT . '/shared');
define('VOLFILE', SETTINGS . '/Audio_Volume_Level');
define('WIFI_HELPER', SCRIPTS . '/helperscripts/inc.wifiManage.sh');

error_reporting(E_ALL);
ini_set('display_errors', '0');

/* ---------- helpers ---------- */

function out($data, $code = 200) {
    http_response_code($code);
    header('Content-Type: application/json');
    header('Cache-Control: no-store');
    // file names that are not UTF-8 must not empty the whole answer
    echo json_encode($data, JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}
function fail($msg, $code = 400) { out(['error' => $msg], $code); }

function body() {
    static $b = null;
    if ($b === null) {
        $b = json_decode(file_get_contents('php://input'), true);
        if (!is_array($b)) $b = [];
    }
    return $b;
}
function int_in($v, $min, $max, $name = 'value') {
    if (!is_numeric($v) || (int)$v != $v || $v < $min || $v > $max) fail("Bad $name");
    return (int)$v;
}

// run a command without a shell. Returns [exit code, output]
function run(array $argv) {
    $p = proc_open($argv, [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
    if (!is_resource($p)) return [1, ''];
    fclose($pipes[0]);
    $o = stream_get_contents($pipes[1]); fclose($pipes[1]);
    stream_get_contents($pipes[2]); fclose($pipes[2]);
    return [proc_close($p), trim($o)];
}
function sudo(array $argv) { return run(array_merge(['sudo', '-n'], $argv)); }
function script($name, array $args = []) { return sudo(array_merge([SCRIPTS . '/' . $name], $args)); }
// start a command in the background and do not wait
function bg(array $argv) {
    $c = 'sudo -n ' . implode(' ', array_map('escapeshellarg', $argv)) . ' > /dev/null 2>&1 &';
    exec($c);
}

// read KEY="value" lines
function conf_read($file) {
    $r = [];
    $lines = @file($file, FILE_IGNORE_NEW_LINES);
    foreach ($lines ?: [] as $l) {
        if (preg_match('/^([A-Za-z0-9_]+)="(.*)"\s*$/', $l, $m)) $r[$m[1]] = $m[2];
    }
    return $r;
}
function global_conf() {
    if (!file_exists(SETTINGS . '/global.conf')) script('inc.writeGlobalConfig.sh');
    return conf_read(SETTINGS . '/global.conf');
}
function rebuild_global() { script('inc.writeGlobalConfig.sh'); }
function setting_file($name, $value) {
    if (@file_put_contents(SETTINGS . '/' . $name, $value . "\n") === false) fail('Cannot write setting', 500);
}

/* ---------- paths ---------- */

function audio_root() {
    $g = global_conf();
    $p = $g['AUDIOFOLDERSPATH'] ?? trim((string)@file_get_contents(SETTINGS . '/Audio_Folders_Path'));
    return rtrim($p, '/');
}
// real path of a folder/file inside the audio folder, or false
function safe_path($rel) {
    $root = realpath(audio_root());
    if (!$root) return false;
    $p = realpath($root . '/' . ltrim((string)$rel, '/'));
    if ($p === false) return false;
    if ($p !== $root && strpos($p, $root . '/') !== 0) return false;
    return $p;
}
// relative folder name for the scripts (without the audio root)
function rel_path($abs) {
    $root = realpath(audio_root());
    return ltrim(substr($abs, strlen($root)), '/');
}
function folder_arg($rel) {
    $p = safe_path($rel);
    if ($p === false || !is_dir($p) || rel_path($p) === '') fail('Folder not found', 404);
    return rel_path($p);
}
function clean_name($n) {
    $n = trim(preg_replace('/[\x00-\x1f\/\\\\]/', '', (string)$n));
    if ($n === '' || $n[0] === '.' || strlen($n) > 120) fail('Bad name');
    return $n;
}

/* ---------- MPD ---------- */

function mpd(array $cmds) {
    $s = @stream_socket_client('tcp://127.0.0.1:6600', $en, $es, 2);
    if (!$s) return null;
    stream_set_timeout($s, 3);
    fgets($s); // greeting
    $res = [];
    foreach ($cmds as $c) {
        fwrite($s, $c . "\n");
        $lines = [];
        while (($l = fgets($s)) !== false) {
            $l = rtrim($l, "\r\n");
            if ($l === 'OK') break;
            if (strpos($l, 'ACK') === 0) { $lines = []; break; }
            $lines[] = $l;
        }
        $res[] = $lines;
    }
    fwrite($s, "close\n");
    fclose($s);
    return $res;
}
function kv(array $lines) {
    $r = [];
    foreach ($lines as $l) {
        $i = strpos($l, ': ');
        if ($i !== false) $r[substr($l, 0, $i)] = substr($l, $i + 2);
    }
    return $r;
}
function tracks(array $lines) {
    $t = []; $cur = null;
    foreach ($lines as $l) {
        $i = strpos($l, ': ');
        if ($i === false) continue;
        $k = substr($l, 0, $i); $v = substr($l, $i + 2);
        if ($k === 'file') { if ($cur) $t[] = $cur; $cur = ['file' => $v]; }
        elseif ($cur) $cur[$k] = $v;
    }
    if ($cur) $t[] = $cur;
    return $t;
}
function track_title($t) {
    if (!empty($t['Title'])) return $t['Title'];
    if (!empty($t['Name'])) return $t['Name'];
    return preg_replace('/\.[A-Za-z0-9]{2,4}$/', '', basename($t['file'] ?? ''));
}

/* ---------- audio folders, cards ---------- */

const AUDIO_EXT = '/\.(mp3|m4a|m4b|m4r|mp4|aac|ogg|opus|flac|wav|wma|aiff?|ac3)$/i';
const COVERS = ['cover.jpg', 'cover.jpeg', 'cover.png', 'folder.jpg'];

function shortcuts() {
    $r = [];
    foreach (glob(SHARED . '/shortcuts/*') ?: [] as $f) {
        if (!is_file($f) || basename($f) === 'placeholder') continue;
        $r[basename($f)] = trim((string)file_get_contents($f));
    }
    return $r;
}
function folder_opts($abs) {
    $c = conf_read($abs . '/folder.conf');
    return [
        'resume' => ($c['RESUME'] ?? '') === 'ON',
        'shuffle' => ($c['SHUFFLE'] ?? '') === 'ON',
        'single' => ($c['SINGLE'] ?? '') === 'ON',
    ];
}
function scan_folders($abs, $rel, &$out, $cards) {
    $names = @scandir($abs) ?: [];
    natcasesort($names);
    $files = 0; $subs = []; $cover = false; $live = false;
    foreach ($names as $n) {
        if ($n[0] === '.') continue;
        $p = $abs . '/' . $n;
        if (is_dir($p)) { $subs[] = $n; continue; }
        if (preg_match(AUDIO_EXT, $n)) $files++;
        elseif ($n === 'livestream.txt') { $files++; $live = true; }
        elseif (in_array(strtolower($n), COVERS)) $cover = true;
    }
    if ($rel !== '' && ($files > 0 || count($subs) > 0)) {
        $out[] = array_merge([
            'path' => $rel, 'name' => basename($rel), 'files' => $files, 'subs' => count($subs),
            'cover' => $cover, 'live' => $live, 'cards' => $cards[$rel] ?? [],
        ], folder_opts($abs));
    }
    foreach ($subs as $n) scan_folders($abs . '/' . $n, ($rel === '' ? '' : $rel . '/') . $n, $out, $cards);
}

function cmd_defs() {
    $defs = []; $sec = ''; $desc = '';
    $lines = @file(SETTINGS . '/rfid_trigger_play.conf.sample', FILE_IGNORE_NEW_LINES) ?: [];
    foreach ($lines as $l) {
        if (strpos($l, '### ') === 0) $desc = trim(substr($l, 4));
        elseif (strpos($l, '## ') === 0) $sec = trim(substr($l, 3));
        elseif (preg_match('/^([A-Z0-9_]+)="%\1%"$/', $l, $m)) $defs[$m[1]] = ['key' => $m[1], 'section' => $sec, 'label' => $desc];
    }
    return $defs;
}
function check_card_id($id) {
    if (!preg_match('/^[0-9A-Za-z_-]{1,40}$/', (string)$id)) fail('Bad card ID');
    return (string)$id;
}

/* ---------- timers (at queues) ---------- */

function queue_minutes($q) {
    list(, $o) = sudo(['atq', '-q', $q]);
    if ($o === '') return 0;
    $t = preg_split('/\s+/', trim(strtok($o, "\n")));
    // id, weekday, month, day, time, year, queue, user
    if (count($t) < 6) return 0;
    $ts = strtotime($t[2] . ' ' . $t[3] . ' ' . $t[5] . ' ' . $t[4]);
    return $ts ? max(0, (int)round(($ts - time()) / 60)) : 0;
}

/* ---------- system info ---------- */

function throttle_text() {
    list(, $o) = sudo(['vcgencmd', 'get_throttled']);
    if (!preg_match('/0x([0-9a-fA-F]+)/', $o, $m)) return '';
    $v = hexdec($m[1]);
    if ($v === 0) return 'OK';
    $codes = [0 => 'under-voltage', 1 => 'frequency capped', 2 => 'throttled', 3 => 'temperature limit',
        16 => 'under-voltage occurred', 17 => 'frequency cap occurred', 18 => 'throttling occurred', 19 => 'temperature limit occurred'];
    $r = [];
    foreach ($codes as $bit => $txt) if ($v & (1 << $bit)) $r[] = $txt;
    return implode(', ', $r);
}

/* ---------- request ---------- */

$a = $_GET['a'] ?? '';
$post = $_SERVER['REQUEST_METHOD'] === 'POST';
if ($post && empty($_SERVER['HTTP_X_PHONIEBOX'])) fail('Forbidden', 403);
// everything except the reads changes something: POST only
$reads = ['state', 'queue', 'cover', 'library', 'cards', 'settings', 'system', 'wifi', 'bluetooth'];
if (!$post && !in_array($a, $reads, true)) fail('POST only', 405);
$b = $post ? body() : [];

switch ($a) {

/* ===== reads ===== */

case 'state':
    $r = mpd(['status', 'currentsong']);
    if (!$r) out(['online' => false]);
    $s = kv($r[0]); $c = kv($r[1]);
    $dur = (float)($s['duration'] ?? $c['duration'] ?? $c['Time'] ?? 0);
    out([
        'online' => true,
        'state' => $s['state'] ?? 'stop',
        'volume' => (int)($s['volume'] ?? 0),
        'muted' => file_exists(VOLFILE),
        'repeat' => ($s['repeat'] ?? '0') === '1' ? (($s['single'] ?? '0') === '1' ? 'single' : 'playlist') : 'off',
        'length' => (int)($s['playlistlength'] ?? 0),
        'pos' => isset($s['song']) ? (int)$s['song'] : -1,
        'elapsed' => (float)($s['elapsed'] ?? 0),
        'duration' => $dur,
        'file' => $c['file'] ?? '',
        'title' => $c ? track_title($c) : '',
        'artist' => $c['Artist'] ?? ($c['Name'] ?? ''),
        'album' => $c['Album'] ?? '',
    ]);

case 'queue':
    $r = mpd(['playlistinfo']);
    $q = [];
    foreach (tracks($r[0] ?? []) as $t) {
        $q[] = ['title' => track_title($t), 'artist' => $t['Artist'] ?? '', 'time' => (int)($t['Time'] ?? 0)];
    }
    out(['queue' => $q]);

case 'cover':
    $f = (string)($_GET['f'] ?? '');
    $dir = safe_path(dirname($f));
    if ($dir !== false && is_dir($dir)) {
        foreach (COVERS as $n) {
            if (is_file($dir . '/' . $n)) {
                $mt = filemtime($dir . '/' . $n);
                header('Content-Type: ' . (substr($n, -4) === '.png' ? 'image/png' : 'image/jpeg'));
                header('Cache-Control: max-age=3600');
                header('Last-Modified: ' . gmdate('D, d M Y H:i:s', $mt) . ' GMT');
                readfile($dir . '/' . $n);
                exit;
            }
        }
    }
    http_response_code(404);
    exit;

case 'library':
    $root = realpath(audio_root());
    $cards = [];
    foreach (shortcuts() as $id => $folder) $cards[$folder][] = $id;
    $list = [];
    if ($root) scan_folders($root, '', $list, $cards);
    out(['folders' => $list]);

case 'cards':
    $conf = conf_read(SETTINGS . '/rfid_trigger_play.conf');
    $cmds = [];
    foreach (cmd_defs() as $k => $d) {
        $id = $conf[$k] ?? '';
        $d['id'] = (strpos($id, '%') === 0) ? '' : $id;
        $cmds[] = $d;
    }
    $cards = [];
    foreach (shortcuts() as $id => $folder) {
        $cards[] = ['id' => $id, 'folder' => $folder, 'ok' => safe_path($folder) !== false && $folder !== ''];
    }
    $last = trim((string)@file_get_contents(SETTINGS . '/Latest_RFID'));
    out([
        'cards' => $cards, 'commands' => $cmds, 'last' => $last,
        'lastAge' => $last !== '' ? max(0, time() - (int)@filemtime(SETTINGS . '/Latest_RFID')) : null,
    ]);

case 'settings':
    $g = global_conf();
    out([
        'maxvolume' => (int)($g['AUDIOVOLMAXLIMIT'] ?? 100),
        'startupvolume' => (int)($g['AUDIOVOLSTARTUP'] ?? 0),
        'bootvolume' => (int)($g['AUDIOVOLBOOT'] ?? 0),
        'volstep' => (int)($g['AUDIOVOLCHANGESTEP'] ?? 3),
        'idletime' => (int)($g['IDLETIMESHUTDOWN'] ?? 0),
        'secondswipe' => $g['SECONDSWIPE'] ?? 'RESTART',
        'secondswipepause' => (int)($g['SECONDSWIPEPAUSE'] ?? 0),
        'secondswipecontrols' => $g['SECONDSWIPEPAUSECONTROLS'] ?? 'ON',
        'swipeplace' => $g['SWIPEORPLACE'] ?? 'SWIPENOTPLACE',
        'timers' => [
            'stopafter' => queue_minutes('s'),
            'shutdownafter' => queue_minutes('t'),
            'fadeshutdown' => queue_minutes('q'),
            'idle' => queue_minutes('i'),
        ],
    ]);

case 'system':
    list(, $t) = sudo(['vcgencmd', 'measure_temp']);
    list(, $ssid) = sudo(['iwgetid', '-r']);
    out([
        'temp' => preg_replace('/^temp=/', '', $t),
        'throttle' => throttle_text(),
        'diskFree' => (float)@disk_free_space('/'),
        'diskTotal' => (float)@disk_total_space('/'),
        'version' => trim((string)@file_get_contents(SETTINGS . '/version-number')),
        'ssid' => $ssid,
    ]);

case 'wifi':
    list(, $act) = sudo(['iwgetid', '-r']);
    list(, $o) = sudo(['bash', '-c', 'source "$0"; list_wireless_networks', WIFI_HELPER]);
    $nets = [];
    foreach (explode("\n", $o) as $l) {
        if ($l === '') continue;
        $p = explode("\t", $l);
        $nets[] = ['ssid' => $p[0], 'prio' => (int)($p[1] ?? 0), 'active' => $p[0] === $act];
    }
    out(['active' => $act, 'networks' => $nets]);

case 'bluetooth':
    list(, $st) = sudo(['/usr/local/bin/bt-pairing.sh', 'status']);
    list(, $o) = sudo(['bluetoothctl', 'paired-devices']);
    $dev = [];
    foreach (explode("\n", $o) as $l) {
        if (!preg_match('/^Device ([0-9A-F:]{17}) (.*)$/i', $l, $m)) continue;
        list(, $info) = sudo(['bluetoothctl', 'info', $m[1]]);
        $dev[] = ['mac' => $m[1], 'name' => $m[2], 'connected' => (bool)preg_match('/Connected: yes/', $info)];
    }
    out(['pairing' => $st === 'on', 'devices' => $dev]);

/* ===== player ===== */

case 'player':
    $cmd = $b['cmd'] ?? '';
    $map = [
        'toggle' => ['-c=playerpause'], 'play' => ['-c=playerplay'], 'next' => ['-c=playernext'],
        'prev' => ['-c=playerprev'], 'stop' => ['-c=playerstop'], 'mute' => ['-c=mute'],
        'repeat_off' => ['-c=playerrepeat', '-v=off'], 'repeat_playlist' => ['-c=playerrepeat', '-v=playlist'],
        'repeat_single' => ['-c=playerrepeat', '-v=single'],
    ];
    if ($cmd === 'seek') {
        $v = (string)($b['value'] ?? '');
        if (!preg_match('/^[+-]?\d{1,6}$/', $v)) fail('Bad value');
        script('playout_controls.sh', ['-c=playerseek', '-v=' . $v]);
    } elseif (isset($map[$cmd])) {
        script('playout_controls.sh', $map[$cmd]);
    } else {
        fail('Unknown command');
    }
    out(['ok' => true]);

case 'volume':
    $g = global_conf();
    $v = int_in($b['value'] ?? null, 0, 100, 'volume');
    $v = min($v, (int)($g['AUDIOVOLMAXLIMIT'] ?? 100));
    if (file_exists(VOLFILE) && !@unlink(VOLFILE)) sudo(['rm', '-f', VOLFILE]);
    mpd(['setvol ' . $v]);
    out(['volume' => $v]);

case 'play_track':
    $pos = int_in($b['pos'] ?? null, 0, 100000, 'position');
    mpd(['play ' . $pos]);
    out(['ok' => true]);

case 'play_folder':
    $f = folder_arg($b['folder'] ?? '');
    $args = ['-d=' . $f];
    if (!empty($b['recursive'])) $args[] = '-v=recursive';
    script('rfid_trigger_play.sh', $args);
    out(['ok' => true]);

case 'play_last':
    $f = trim((string)@file_get_contents(SETTINGS . '/Latest_Folder_Played'));
    $pl = trim((string)@file_get_contents(SETTINGS . '/Latest_Playlist_Played'));
    if ($f === '' || safe_path($f) === false) fail('Nothing played yet');
    $args = ['-d=' . $f];
    if (substr($pl, -8) === '-%RCRSV%') $args[] = '-v=recursive';
    script('rfid_trigger_play.sh', $args);
    out(['ok' => true]);

/* ===== library ===== */

case 'folder_opt':
    $f = folder_arg($b['folder'] ?? '');
    $on = !empty($b['on']);
    $map = [
        'resume' => ['resume_play.sh', 'enableresume', 'disableresume'],
        'shuffle' => ['shuffle_play.sh', 'enableshuffle', 'disableshuffle'],
        'single' => ['single_play.sh', 'singleenable', 'singledisable'],
    ];
    $k = $b['key'] ?? '';
    if (!isset($map[$k])) fail('Unknown option');
    script($map[$k][0], ['-c=' . $map[$k][$on ? 1 : 2], '-d=' . $f]);
    out(['ok' => true]);

case 'folder_create':
    $name = clean_name($b['name'] ?? '');
    $parent = ($b['parent'] ?? '') === '' ? realpath(audio_root()) : safe_path($b['parent']);
    if ($parent === false || !is_dir($parent)) fail('Parent not found', 404);
    $new = $parent . '/' . $name;
    if (file_exists($new)) fail('Folder exists already');
    if (!@mkdir($new, 0777)) fail('Cannot create folder', 500);
    @chmod($new, 0777);
    out(['path' => rel_path($new)]);

case 'upload':
    if (empty($_FILES['files'])) fail('No files received. Check the upload size limits in php.ini.');
    $root = realpath(audio_root());
    $target = ($_POST['folder'] ?? '') === '' ? $root : safe_path($_POST['folder']);
    if ($target === false || !is_dir($target)) fail('Folder not found', 404);
    if (($_POST['newfolder'] ?? '') !== '') {
        $new = $target . '/' . clean_name($_POST['newfolder']);
        if (!is_dir($new) && !@mkdir($new, 0777)) fail('Cannot create folder', 500);
        @chmod($new, 0777);
        $target = $new;
    }
    if ($target === $root) fail('Choose a folder or enter a new folder name');
    $ok = 0; $skipped = [];
    $F = $_FILES['files'];
    foreach ((array)$F['name'] as $i => $name) {
        $name = trim(preg_replace('/[\x00-\x1f\/\\\\]/', '', $name));
        if ($F['error'][$i] !== UPLOAD_ERR_OK || $name === '' || $name[0] === '.'
            || !preg_match('/\.(mp3|m4a|m4b|m4r|mp4|aac|ogg|opus|flac|wav|wma|aiff?|ac3|jpe?g|png)$/i', $name)) {
            $skipped[] = $name; continue;
        }
        if (move_uploaded_file($F['tmp_name'][$i], $target . '/' . $name)) { @chmod($target . '/' . $name, 0666); $ok++; }
        else $skipped[] = $name;
    }
    if ($ok > 0) bg([SCRIPTS . '/playout_controls.sh', '-c=scan']);
    out(['uploaded' => $ok, 'skipped' => $skipped, 'folder' => rel_path($target)]);

case 'scan':
    bg([SCRIPTS . '/playout_controls.sh', '-c=scan']);
    out(['ok' => true]);

/* ===== cards ===== */

case 'card_set':
    $id = check_card_id($b['id'] ?? '');
    $f = folder_arg($b['folder'] ?? '');
    $conf = conf_read(SETTINGS . '/rfid_trigger_play.conf');
    if (in_array($id, $conf, true)) fail('This card is a control card already');
    if (@file_put_contents(SHARED . '/shortcuts/' . $id, $f . "\n") === false) fail('Cannot write card', 500);
    @chmod(SHARED . '/shortcuts/' . $id, 0777);
    out(['ok' => true]);

case 'card_delete':
    $id = check_card_id($b['id'] ?? '');
    $p = SHARED . '/shortcuts/' . $id;
    if (is_file($p) && !@unlink($p)) sudo(['rm', '-f', $p]);
    out(['ok' => true]);

case 'card_cmd':
    $defs = cmd_defs();
    $key = $b['key'] ?? '';
    if (!isset($defs[$key])) fail('Unknown command');
    $id = ($b['id'] ?? '') === '' ? '' : check_card_id($b['id']);
    $conf = conf_read(SETTINGS . '/rfid_trigger_play.conf');
    if ($id !== '') {
        foreach ($conf as $k => $v) if ($k !== $key && $v === $id) fail('This card is used for another command');
        if (isset(shortcuts()[$id])) fail('This card is linked to a folder');
    }
    $f = SETTINGS . '/rfid_trigger_play.conf';
    if (!file_exists($f)) @copy(SETTINGS . '/rfid_trigger_play.conf.sample', $f);
    $lines = @file($f, FILE_IGNORE_NEW_LINES) ?: [];
    $val = $id === '' ? '%' . $key . '%' : $id;
    $found = false;
    foreach ($lines as $i => $l) {
        if (strpos($l, $key . '=') === 0) { $lines[$i] = $key . '="' . $val . '"'; $found = true; }
    }
    if (!$found) $lines[] = $key . '="' . $val . '"';
    if (@file_put_contents($f, implode("\n", $lines) . "\n") === false) fail('Cannot write config', 500);
    rebuild_global();
    bg(['systemctl', 'restart', 'phoniebox-rfid-reader.service']);
    out(['ok' => true]);

/* ===== settings ===== */

case 'set':
    $k = $b['key'] ?? '';
    $v = $b['value'] ?? null;
    $g = global_conf();
    $max = (int)($g['AUDIOVOLMAXLIMIT'] ?? 100);
    $times = [0, 2, 5, 10, 15, 20, 30, 45, 60, 120, 180, 240];
    switch ($k) {
    case 'maxvolume':     script('playout_controls.sh', ['-c=setmaxvolume', '-v=' . int_in($v, 5, 100)]); break;
    case 'startupvolume': script('playout_controls.sh', ['-c=setstartupvolume', '-v=' . int_in($v, 0, $max)]); break;
    case 'bootvolume':    script('playout_controls.sh', ['-c=setbootvolume', '-v=' . int_in($v, 0, $max)]); break;
    case 'volstep':       script('playout_controls.sh', ['-c=setvolstep', '-v=' . int_in($v, 1, 15)]); break;
    case 'idletime':
        if (!in_array((int)$v, [0, 10, 15, 20, 30, 45, 60], true)) fail('Bad value');
        script('playout_controls.sh', ['-c=setidletime', '-v=' . (int)$v]); break;
    case 'stopafter':
    case 'shutdownafter':
    case 'fadeshutdown':
        if (!in_array((int)$v, $times, true)) fail('Bad value');
        $c = ['stopafter' => 'playerstopafter', 'shutdownafter' => 'shutdownafter', 'fadeshutdown' => 'shutdownvolumereduction'][$k];
        script('playout_controls.sh', ['-c=' . $c, '-v=' . (int)$v]); break;
    case 'secondswipe':
        if (!in_array($v, ['RESTART', 'PAUSE', 'PLAY', 'SKIPNEXT', 'NOAUDIOPLAY'], true)) fail('Bad value');
        setting_file('Second_Swipe', $v); rebuild_global(); break;
    case 'secondswipepause':
        setting_file('Second_Swipe_Pause', int_in($v, 0, 10)); rebuild_global();
        bg(['systemctl', 'restart', 'phoniebox-rfid-reader.service']); break;
    case 'secondswipecontrols':
        if (!in_array($v, ['ON', 'OFF'], true)) fail('Bad value');
        setting_file('Second_Swipe_Pause_Controls', $v); rebuild_global();
        bg(['systemctl', 'restart', 'phoniebox-rfid-reader.service']); break;
    case 'swipeplace':
        if (!in_array($v, ['SWIPENOTPLACE', 'PLACENOTSWIPE'], true)) fail('Bad value');
        setting_file('Swipe_or_Place', $v); rebuild_global();
        bg(['systemctl', 'restart', 'phoniebox-rfid-reader.service']); break;
    default: fail('Unknown setting');
    }
    out(['ok' => true]);

case 'wifi_add':
    $ssid = (string)($b['ssid'] ?? ''); $pass = (string)($b['pass'] ?? '');
    $prio = int_in($b['prio'] ?? 0, 0, 100, 'priority');
    if ($ssid === '' || strlen($ssid) > 32) fail('SSID must be 1 to 32 characters');
    if (strlen($pass) < 8 || strlen($pass) > 63) fail('Password must be 8 to 63 characters');
    sudo(['bash', '-c', 'source "$0"; add_wireless_network "$@"', WIFI_HELPER, 'wlan0', $ssid, $pass, (string)$prio]);
    sudo(['wpa_cli', '-i', 'wlan0', 'reconfigure']);
    out(['ok' => true]);

case 'wifi_remove':
    $ssid = (string)($b['ssid'] ?? '');
    if ($ssid === '') fail('Bad SSID');
    sudo(['bash', '-c', 'source "$0"; remove_wireless_network "$1"', WIFI_HELPER, $ssid]);
    out(['ok' => true]);

case 'bt_pair':
    $c = ($b['mode'] ?? 'start') === 'stop' ? 'stop' : 'start';
    sudo(['/usr/local/bin/bt-pairing.sh', $c]);
    out(['ok' => true]);

case 'bt_forget':
    $mac = (string)($b['mac'] ?? '');
    if (!preg_match('/^[0-9A-F:]{17}$/i', $mac)) fail('Bad address');
    sudo(['bluetoothctl', 'remove', $mac]);
    out(['ok' => true]);

case 'power':
    $c = $b['cmd'] ?? '';
    if (!in_array($c, ['shutdown', 'reboot'], true)) fail('Unknown command');
    bg([SCRIPTS . '/playout_controls.sh', '-c=' . $c]);
    out(['ok' => true]);

default:
    fail('Unknown action', 404);
}
