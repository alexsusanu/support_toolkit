<#
.SYNOPSIS
    Generic REST API test helpers for connectivity, auth and smoke tests.

.DESCRIPTION
    A small set of PowerShell functions for quickly probing a REST API
    during incident triage:
      Test-ApiConnectivity   - TCP reachability on a host/port
      Test-ApiTls            - TLS handshake + certificate info
      Get-ApiSession         - obtain a session cookie / token
      Invoke-ApiGet          - authenticated GET
      Invoke-ApiPost         - authenticated POST (JSON body)
      Measure-ApiResponse    - time a request end-to-end

    All functions default to an example host; override -BaseUrl per call.

.EXAMPLE
    Test-ApiConnectivity -ApiHost "api.example.com" -Ports @(443)

.EXAMPLE
    $session = Get-ApiSession -BaseUrl "https://api.example.com" -Username "U001" -Password "secret"
    Invoke-ApiGet -Session $session -Path "/v1/orders/123"
#>

$API_BASE = "https://api.example.com"


function Test-ApiConnectivity {
    <#
    .SYNOPSIS  Quick TCP reachability check.
    .EXAMPLE   Test-ApiConnectivity -ApiHost "api.example.com" -Ports @(443, 80)
    #>
    param(
        [string]$ApiHost = "api.example.com",
        [int[]]$Ports  = @(443)
    )

    foreach ($p in $Ports) {
        $result = Test-NetConnection -ComputerName $ApiHost -Port $p -WarningAction SilentlyContinue
        $status = if ($result.TcpTestSucceeded) { "OK" } else { "FAIL" }
        Write-Host ("{0,-30} {1,5}  {2}" -f $ApiHost, $p, $status)
    }
}


function Test-ApiTls {
    <#
    .SYNOPSIS  TLS handshake + certificate summary.
    .EXAMPLE   Test-ApiTls -ApiHost "api.example.com"
    #>
    param(
        [string]$ApiHost = "api.example.com",
        [int]$Port     = 443
    )

    $tcp = New-Object System.Net.Sockets.TcpClient
    try {
        $tcp.Connect($ApiHost, $Port)
        $ssl = New-Object System.Net.Security.SslStream($tcp.GetStream(), $false, { $true })
        $ssl.AuthenticateAsClient($ApiHost)

        $cert = [System.Security.Cryptography.X509Certificates.X509Certificate2]$ssl.RemoteCertificate
        [pscustomobject]@{
            Host      = $ApiHost
            Protocol  = $ssl.SslProtocol
            Issuer    = $cert.Issuer
            Subject   = $cert.Subject
            NotAfter  = $cert.NotAfter
        }
    } finally {
        if ($ssl) { $ssl.Dispose() }
        $tcp.Close()
    }
}


function Get-ApiSession {
    <#
    .SYNOPSIS  Log in and return a WebSession with cookies.
    .EXAMPLE   $s = Get-ApiSession -BaseUrl $API_BASE -Username "U001" -Password "secret"
    #>
    param(
        [string]$BaseUrl  = $API_BASE,
        [Parameter(Mandatory=$true)][string]$Username,
        [Parameter(Mandatory=$true)][string]$Password
    )

    $body = @{ username = $Username; password = $Password } | ConvertTo-Json
    Invoke-RestMethod -Uri "$BaseUrl/auth/login" `
                      -Method Post `
                      -Body $body `
                      -ContentType "application/json" `
                      -SessionVariable session | Out-Null
    return $session
}


function Invoke-ApiGet {
    <#
    .SYNOPSIS  Authenticated GET.
    .EXAMPLE   Invoke-ApiGet -Session $s -Path "/v1/orders/123"
    #>
    param(
        [Parameter(Mandatory=$true)]$Session,
        [string]$BaseUrl = $API_BASE,
        [Parameter(Mandatory=$true)][string]$Path
    )

    Invoke-RestMethod -Uri "$BaseUrl$Path" -WebSession $Session -Method Get
}


function Invoke-ApiPost {
    <#
    .SYNOPSIS  Authenticated POST with JSON body.
    .EXAMPLE   Invoke-ApiPost -Session $s -Path "/v1/orders" -Body @{ customerId = 42 }
    #>
    param(
        [Parameter(Mandatory=$true)]$Session,
        [string]$BaseUrl = $API_BASE,
        [Parameter(Mandatory=$true)][string]$Path,
        [Parameter(Mandatory=$true)]$Body
    )

    $json = $Body | ConvertTo-Json -Depth 10
    Invoke-RestMethod -Uri "$BaseUrl$Path" `
                      -WebSession $Session `
                      -Method Post `
                      -Body $json `
                      -ContentType "application/json"
}


function Measure-ApiResponse {
    <#
    .SYNOPSIS  Time a single request.
    .EXAMPLE   Measure-ApiResponse -Url "https://api.example.com/health"
    #>
    param(
        [Parameter(Mandatory=$true)][string]$Url,
        [string]$Method = "GET",
        [string]$Body   = $null
    )

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        if ($Body) {
            $resp = Invoke-WebRequest -Uri $Url -Method $Method -Body $Body -ContentType "application/json" -UseBasicParsing
        } else {
            $resp = Invoke-WebRequest -Uri $Url -Method $Method -UseBasicParsing
        }
        $sw.Stop()
        [pscustomobject]@{
            Url        = $Url
            Method     = $Method
            Status     = $resp.StatusCode
            ElapsedMs  = $sw.ElapsedMilliseconds
        }
    } catch {
        $sw.Stop()
        [pscustomobject]@{
            Url        = $Url
            Method     = $Method
            Status     = "ERROR: $($_.Exception.Message)"
            ElapsedMs  = $sw.ElapsedMilliseconds
        }
    }
}


Write-Host ""
Write-Host "API test helpers loaded:"
Write-Host "    Test-ApiConnectivity   - TCP reachability"
Write-Host "    Test-ApiTls            - TLS + certificate info"
Write-Host "    Get-ApiSession         - log in, return WebSession"
Write-Host "    Invoke-ApiGet          - authenticated GET"
Write-Host "    Invoke-ApiPost         - authenticated POST"
Write-Host "    Measure-ApiResponse    - time a single request"
Write-Host ""
