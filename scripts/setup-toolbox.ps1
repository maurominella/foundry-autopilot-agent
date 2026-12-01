$ErrorActionPreference = "Stop"

function Invoke-Checked {
    param([scriptblock] $Script, [string] $What)

    & $Script
    if ($LASTEXITCODE -ne 0) {
        throw "$What failed (exit $LASTEXITCODE)."
    }
}

$toolboxName = "foundry-autopilot-tools"
$projectEndpoint = $env:AZURE_AI_PROJECT_ENDPOINT
if (-not $projectEndpoint) {
    throw "AZURE_AI_PROJECT_ENDPOINT is required to create the Foundry Toolbox."
}

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    Invoke-Checked {
        azd ai project set $projectEndpoint
    } "Selecting the Foundry project"

    $toolboxListJson = azd ai toolbox list --output json
    if ($LASTEXITCODE -ne 0) {
        throw "Listing Foundry Toolboxes failed (exit $LASTEXITCODE). No Toolbox creation was attempted."
    }

    $toolboxList = $toolboxListJson | ConvertFrom-Json -ErrorAction Stop
    if ($toolboxList.toolboxes -isnot [System.Array]) {
        throw "Unexpected Toolbox inventory response: expected a 'toolboxes' array. No Toolbox creation was attempted."
    }

    $matchingToolboxes = @($toolboxList.toolboxes | Where-Object { $_.name -eq $toolboxName })
    if ($matchingToolboxes.Count -gt 1) {
        throw "Toolbox inventory contains multiple entries named '$toolboxName'."
    }
    $toolboxExists = ($matchingToolboxes.Count -eq 1)

    if ($toolboxExists) {
        if (-not $matchingToolboxes[0].default_version) {
            throw "Toolbox '$toolboxName' exists but has no default version. Publish a version before continuing."
        }
        Write-Host "Toolbox '$toolboxName' already exists; keeping its default version."
    }
    else {
        Invoke-Checked {
            azd ai toolbox create $toolboxName --from-file ./toolbox.yaml --no-prompt
        } "Creating Toolbox '$toolboxName'"
    }

    $consumerEndpoint = (
        "$($projectEndpoint.TrimEnd('/'))/toolboxes/" +
        "$toolboxName/mcp?api-version=v1"
    )
    Invoke-Checked {
        azd env set TOOLBOX_ENDPOINT $consumerEndpoint
    } "Saving TOOLBOX_ENDPOINT"
    $env:TOOLBOX_ENDPOINT = $consumerEndpoint

    Write-Host "Toolbox consumer endpoint: $consumerEndpoint"
}
finally {
    Pop-Location
}
