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
if (!$preview -and ($roles.Values -match '_THREAD_ID$')) { throw 'Заполни локальные ID ролей' }
$scope = 'general'
$tracked = $Kind -in 'intake','source'
if ($tracked) {
    if (!$Issue) { throw 'Для приёма заявки нужен номер issue' }
    $scope = "#$Issue"
    $deferred = Get-Content -LiteralPath (Join-Path $root 'SFA_GO_DEFERRED.json') -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
    if ($deferred.Contains([string]$Issue)) { throw 'Задача в реестре отсрочек. Не передавай её как новую.' }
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
    $receipts = Join-Path $root ".sfa-relay/issue-$Issue"
    $claim = Join-Path $receipts "$from.txt"
    if ($Kind -eq 'source') {
        if ($from -ne 'Pulse' -or $To -ne 'Router') { throw 'Сверку источника передаёт только Pulse в Router' }
        if ((Test-Path -LiteralPath (Join-Path $receipts 'Router.txt')) -or
            !(Select-String -LiteralPath (Join-Path $receipts 'Inbox.txt') -Pattern '^queued [0-9a-f-]{36}$' -Quiet)) {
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
if ($tracked) {
    # CreateNew исключает параллельную отправку. При обрыве оставь событие для сверки.
    [void][IO.Directory]::CreateDirectory($receipts)
    $file = [IO.File]::Open($claim, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        $file.Write([Text.Encoding]::UTF8.GetBytes("$([DateTime]::UtcNow.ToString('o')) $header`n"))
    } finally { $file.Dispose() }
}
Write-Output $header
$reply = & $codex queue --thread $roles[$To] --message $body
if ($LASTEXITCODE -ne 0 -or ($reply -join "`n") -notmatch "Queued message ([0-9a-f-]+) for thread $($roles[$To])\.") {
    throw 'Приём не подтверждён. Сверь событие в целевом треде до любых повторов.'
}
if ($tracked) { Add-Content -LiteralPath $claim -Encoding utf8 -Value "queued $($Matches[1])" }
Write-Output $reply
