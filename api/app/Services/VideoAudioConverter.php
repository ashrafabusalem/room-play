<?php

namespace App\Services;

use Symfony\Component\Process\Process;

class VideoAudioConverter
{
    public function available(): bool
    {
        return is_executable('/usr/bin/ffmpeg') && is_executable('/usr/bin/ffprobe');
    }

    public function convert(string $input, string $output): void
    {
        $probe = new Process(['/usr/bin/ffprobe', '-v', 'error', '-protocol_whitelist', 'file,pipe', '-show_entries', 'stream=codec_type:format=duration', '-of', 'json', $input]);
        $probe->setWorkingDirectory(dirname($input))->setTimeout(10)->mustRun();
        $info = json_decode($probe->getOutput(), true, flags: JSON_THROW_ON_ERROR);
        if (! collect($info['streams'] ?? [])->contains(fn ($stream) => ($stream['codec_type'] ?? null) === 'audio')) {
            throw new MusicConversionException('no_audio');
        }
        $duration = (float) ($info['format']['duration'] ?? 0);
        if ($duration <= 0 || $duration > 1200) {
            throw new MusicConversionException('too_long');
        }
        $process = new Process(['/usr/bin/ffmpeg', '-nostdin', '-v', 'error', '-protocol_whitelist', 'file,pipe', '-i', $input, '-map', '0:a:0', '-vn', '-sn', '-dn', '-map_metadata', '-1', '-ac', '2', '-ar', '44100', '-codec:a', 'libmp3lame', '-b:a', '128k', '-threads', '1', '-t', '1200', '-fs', '25165825', '-y', $output]);
        $process->setWorkingDirectory(dirname($input))->disableOutput()->setTimeout(95)->mustRun();
        if (! is_file($output) || filesize($output) < 1 || filesize($output) > 24 * 1024 * 1024) {
            throw new MusicConversionException('conversion_failed');
        }
    }
}
