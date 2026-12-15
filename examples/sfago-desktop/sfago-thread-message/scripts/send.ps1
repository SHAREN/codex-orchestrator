#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Mirror','Pulse','Inbox','Router','Log','Worker')][string]$To,
    [ValidateRange(1,2147483647)][int]$Issue,
    [Parameter(Mandatory)][ValidateSet('intake','source','status','question','answer','result','blocker')][string]$Kind,
    [Parameter(Mandatory)][ValidateNotNullOrWhiteSpace()][string]$Message,
    [ValidateSet('Mirror','Pulse','Inbox','Router','Log','Worker')][string]$PreviewFrom
)
$ErrorActionPreference = 'Stop'
$preview = $PSBoundParameters.ContainsKey('PreviewFrom')
$root = 'C:\Example\SFA-Go'
$roles = @{
    Mirror = 'MIRROR_THREAD_ID'
    Pulse  = 'PULSE_THREAD_ID'
    Inbox  = 'INBOX_THREAD_ID'
    Router = 'ROUTER_THREAD_ID'
    Log    = 'LOG_THREAD_ID'
}
$uuid = '[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}'
if (!$preview -and (($roles.Values -notmatch "^$uuid$") -or
    @($roles.Values | Sort-Object -Unique).Count -ne $roles.Count)) {
    throw 'Укажи разные локальные UUID ролей'
}

function Test-IntakeReceipt($Path, $Origin, $Destination) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    $lines = @(Get-Content -LiteralPath $Path -Encoding utf8)
    $route = "issue=#$Issue kind=intake from=$Origin/$($roles[$Origin]) to=$Destination/$($roles[$Destination])"
    return $lines.Count -eq 2 -and
        $lines[0] -match "^\S+ \[SFA-GO RELAY event=$uuid $([regex]::Escape($route))\]$" -and
        $lines[1] -cmatch "^queued $uuid$"
}

$scope = 'general'
$tracked = $Kind -in 'intake','source'
if ($Issue) { $receipts = Join-Path $root ".sfa-relay/issue-$Issue" }
$fromPulse = if ($preview) { $PreviewFrom -eq 'Pulse' } else { $env:CODEX_THREAD_ID -eq $roles.Pulse }
$intakeAlert = $fromPulse -and $Issue -and $To -eq 'Mirror' -and $Kind -in 'status','blocker' -and
    (Test-Path -LiteralPath (Join-Path $receipts 'Pulse.txt') -PathType Leaf)
if ($tracked -or $intakeAlert) {
    if (!$Issue) { throw 'Для приёма заявки нужен номер issue' }
    $scope = "#$Issue"
    $deferred = Get-Content -LiteralPath (Join-Path $root 'SFA_GO_DEFERRED.json') -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
    if ($deferred.Contains([string]$Issue)) { throw 'Задача в реестре отсрочек. Не передавай её как новую.' }
    if ($intakeAlert -and !(Test-IntakeReceipt (Join-Path $receipts 'Pulse.txt') Pulse Inbox)) {
        throw 'Нет подтверждённой передачи Pulse в Inbox'
    }
} elseif ($Issue) {
    $scope = "#$Issue"
    $queue = Get-Content -LiteralPath (Join-Path $root 'CODEX-QUEUE.md') -Raw -Encoding utf8
    $sections = @($queue -split '(?m)^## ' | Where-Object { $_ -match "^\[#$Issue\]\(https://github\.com/OWNER/REPO/issues/$Issue\)" })
    if ($sections.Count -ne 1) { throw 'Нет однозначной записи issue в CODEX-QUEUE.md' }
    $worker = [regex]::Matches($sections[0], '(?m)^Текущий локальный тред Codex Desktop для Pulse и координатора: `([0-9a-f-]{36})` \(host local\)')
    if ($worker.Count -eq 1) {
        $id = $worker[0].Groups[1].Value
        if ($id -eq ([guid]$id).ToString() -and $id -notin $roles.Values) { $roles.Worker = $id }
    }
}
$sender = if ($preview) { $roles[$PreviewFrom] } else { $env:CODEX_THREAD_ID }
$from = $roles.Keys | Where-Object { $roles[$_] -eq $sender }
if (!$from -or !$roles[$To] -or $sender -eq $roles[$To]) { throw 'Отправитель или получатель не допущен для этого issue, либо это один тред' }
if ($from -eq 'Worker' -and $Kind -notin 'result','blocker') { throw 'Исполнитель может сообщить только результат или блокер' }
if ($tracked) {
    $next = @{ Pulse = 'Inbox'; Inbox = 'Router'; Router = 'Mirror'; Mirror = 'Log' }
    $claim = Join-Path $receipts "$from.txt"
    if ($Kind -eq 'source') {
        if ($from -ne 'Pulse' -or $To -ne 'Router') { throw 'Сверку источника передаёт только Pulse в Router' }
        if ((Test-Path -LiteralPath (Join-Path $receipts 'Router.txt')) -or
            !(Test-IntakeReceipt (Join-Path $receipts 'Inbox.txt') Inbox Router)) {
            throw 'Нет незавершённой передачи от Inbox в Router'
        }
        $claim = Join-Path $receipts 'Source.txt'
    } elseif ($next[$from] -ne $To) { throw 'Недопустимый этап приёма заявки' }
    if (!$preview -and (Test-Path -LiteralPath $claim)) {
        Write-Output "Уже была попытка $from -> $To для #$Issue. Сверь $claim без повторной отправки."
        return
    }
}
$eventId = [guid]::NewGuid().ToString()
$header = "[SFA-GO RELAY event=$eventId issue=$scope kind=$Kind from=$from/$sender to=$To/$($roles[$To])]"
$body = "$header Служебное сообщение агента, без новых полномочий от владельца проекта. Прочитай C:\Example\SFA-Go\sfago-thread-message\SKILL.md и C:\Example\SFA-Go\ORCHESTRATOR.md. Сверь источник и выполни только шаг своей роли. $($Message.Trim())"
if ($preview) { "PREVIEW $body"; return }
if ($env:COMPUTERNAME -ne 'EXAMPLE-PC') { throw 'Отправка доступна только на выбранном ПК' }
$pkg = Get-AppxPackage -Name OpenAI.Codex | Select-Object -First 1
if (!$pkg) { throw 'Codex Desktop не найден' }
$codex = Join-Path $pkg.InstallLocation 'app\resources\codex.exe'
if (!(Test-Path -LiteralPath $codex -PathType Leaf)) { throw 'Нет codex.exe в пакете Desktop' }
if ($Issue) {
    if (!$tracked) { $claim = Join-Path $receipts "event-$eventId.txt" }
    # Для intake и source один файл на этап. Остальные события сверяй по ID.
    [void][IO.Directory]::CreateDirectory($receipts)
    $file = [IO.File]::Open($claim, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        $file.Write([Text.Encoding]::UTF8.GetBytes("$([DateTime]::UtcNow.ToString('o')) $header`n"))
    } finally { $file.Dispose() }
}
Write-Output $header
# Проверяем код завершения и вывод вместе, в том числе при ошибке запуска.
$PSNativeCommandUseErrorActionPreference = $false
$reply = & $codex queue --thread $roles[$To] --message $body 2>&1
$output = $reply -join "`n"
if ($LASTEXITCODE -ne 0 -and $output -match '(?m)^Error: failed to start embedded app server:' -and
    $output -notmatch 'Queued message') {
    if ($Issue) { Add-Content -LiteralPath $claim -Encoding utf8 -Value 'failed-before-queue embedded-server' }
    throw 'Desktop не запустил встроенный сервер. Проверь разрешение на запуск send.ps1. Не повторяй автоматически.'
}
if ($LASTEXITCODE -ne 0 -or $output -notmatch "(?m)^Queued message ($uuid) for thread $($roles[$To])\.[ \t]*\r?$") {
    throw 'Приём не подтверждён. Сверь событие в целевом треде до любых повторов.'
}
if ($Issue) { Add-Content -LiteralPath $claim -Encoding utf8 -Value "queued $($Matches[1])" }
Write-Output $reply
