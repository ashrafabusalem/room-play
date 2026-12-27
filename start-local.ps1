# Starts the Room Play backend locally, each part in its own window:
#   API + admin   http://127.0.0.1:8000
#   Realtime      ws://127.0.0.1:8080
#   Queue worker  sends broadcasts and (logged, never sent) emails
#
# WAMP must be running: the database is its MariaDB on port 3307.
# Close a window to stop that part.

$php = 'C:\wamp64\bin\php\php8.3.28\php.exe'
$api = Join-Path $PSScriptRoot 'api'

# WAMP's PHP loads Xdebug, which makes every request much slower.
$env:XDEBUG_MODE = 'off'

$parts = @(
    @{ Port = 8000; Arguments = 'artisan serve --host=127.0.0.1 --port=8000' },
    @{ Port = 8080; Arguments = 'artisan reverb:start --host=127.0.0.1 --port=8080' },
    @{ Port = $null; Arguments = 'artisan queue:work --sleep=1 --tries=3' }
)

foreach ($part in $parts) {
    if ($part.Port -and (Get-NetTCPConnection -State Listen -LocalPort $part.Port -ErrorAction SilentlyContinue)) {
        Write-Host "Port $($part.Port) is already in use, skipping: $($part.Arguments)"
        continue
    }
    Start-Process -FilePath $php -ArgumentList $part.Arguments -WorkingDirectory $api
    Write-Host "Started: $($part.Arguments)"
}
