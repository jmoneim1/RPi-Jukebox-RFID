#!/usr/bin/php
<?php
/*
* Prints an m3u playlist for a folder in the audio folders path.
*   ./playlist_recursive_by_folder.php --folder "Album"
*   ./playlist_recursive_by_folder.php --folder "Album" --list recursive
* A folder with livestream.txt gives the URL in that file.
*/

$Audio_Folders_Path = trim(file_get_contents(dirname(__FILE__).'/../settings/Audio_Folders_Path'));
$opts = getopt("", ["folder:", "list:"]);
$Folder_Path = $Audio_Folders_Path."/".($opts['folder'] ?? '');

// all subfolders, including the folder itself (no trailing slash)
function dir_list_recursively($rootdir) {
    $paths = array($rootdir);
    try {
        $iter = new RecursiveIteratorIterator(
            new RecursiveDirectoryIterator($rootdir, RecursiveDirectoryIterator::SKIP_DOTS + RecursiveDirectoryIterator::FOLLOW_SYMLINKS),
            RecursiveIteratorIterator::SELF_FIRST,
            RecursiveIteratorIterator::CATCH_GET_CHILD // ignore "Permission denied"
        );
        foreach ($iter as $path => $dir) {
            if ($dir->isDir()) {
                $paths[] = $path;
            }
        }
    } catch (UnexpectedValueException $e) {
    }
    return $paths;
}

$folders = array();
if (isset($opts['folder']) && file_exists($Folder_Path)) {
    if (($opts['list'] ?? '') == "recursive") {
        $folders = dir_list_recursively($Folder_Path);
    } else {
        $folders = array($Folder_Path);
    }
    usort($folders, 'strnatcasecmp');
}

$files_playlist = array();
foreach ($folders as $folder) {
    if (file_exists($folder."/livestream.txt")) {
        $folder_files = array(trim(file_get_contents($folder."/livestream.txt")));
    } else {
        $folder_files = array();
        foreach (scandir($folder) as $name) {
            if (
                $name[0] == '.'                               // hidden files, . and ..
                || preg_match('/\.(m3u|png)$/i', $name)      // playlists, pictures
                || $name == 'Thumbs.db'
                || $name == 'folder.conf' || $name == 'cover.jpg' || $name == 'title.txt'
                || is_dir($folder."/".$name)
            ) {
                continue;
            }
            // MPD gets the full path (it lies inside the music directory)
            $folder_files[] = $folder."/".$name;
        }
        usort($folder_files, 'strnatcasecmp');
    }
    $files_playlist = array_merge($files_playlist, $folder_files);
}

foreach ($files_playlist as $file) {
    if ($file != "") {
        print $file."\n";
    }
}
