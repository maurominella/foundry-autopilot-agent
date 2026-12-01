# 🤖 Foundry Autopilot Agent Example

## Preparation: Create an environment and select a model

Before running `azd provision`, authenticate with `az login` and `azd auth login`
(see Quick Start below), then complete the preparation steps below.

### 1. Name the application and create the environment

This walkthrough uses the following names:

| Setting | Name | Purpose |
|---------|------|---------|
| Application | `foundry-autopilot-quickstart` | Identifies this Microsoft Foundry Autopilot quickstart project |
| Environment | `autopilot01` | Identifies your first installation and stores its deployment configuration |
| Resource group | `rg-autopilot01-uksouth` | Contains the Azure resources for this installation |

Set the top-level `name` field in [azure.yaml](./azure.yaml) to:

```yaml
name: foundry-autopilot-quickstart
```

Create the environment once, before provisioning:

```bash
azd env new autopilot01
```

An `azd` environment is a locally saved set of configuration values, not an Azure
resource or a Python virtual environment. Creating it makes it active, but the
commands below also specify `--environment autopilot01` explicitly so they do not
depend on whichever environment is active later. If it already exists, skip
`azd env new`; use `azd env list` to see saved environments.

### 2. Find an available model version

The defaults in [infra/main.bicep](./infra/main.bicep) are `gpt-chat-latest`,
version `2026-05-28`. That combination may not be available in your chosen region.
You can keep `uksouth` and override the existing `modelName` and `modelVersion`
parameters without changing the Bicep defaults.

For example, list the versions of `gpt-5.4` advertised in UK South for your active
Azure CLI subscription:

```bash
az cognitiveservices model list --location uksouth --query "[?model.name=='gpt-5.4'].model.version" --output json
```

The observed result included version `2026-03-05` twice. Duplicate entries do not require separate deployments. An empty result means the model is not listed for that region and subscription.

The deployment uses SKU `GlobalStandard` with capacity `5`, configured in
[infra/modules/project.bicep](./infra/modules/project.bicep). A query returning `skus: null` does not confirm SKU availability: the selected model/version must also support `GlobalStandard`, and your subscription must have sufficient quota.

### 3. Connect azd environment variables to Bicep parameters

[infra/main.parameters.json](./infra/main.parameters.json) maps the `azd`
environment values to Bicep parameters as follows:

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    "environmentName": {
      "value": "${AZURE_ENV_NAME}"
    },
    "location": {
      "value": "${AZURE_LOCATION}"
    },
    "principalId": {
      "value": "${AZURE_PRINCIPAL_ID}"
    },
    "modelName": {
      "value": "${AZURE_MODEL_NAME}"
    },
    "modelVersion": {
      "value": "${AZURE_MODEL_VERSION}"
    }
  }
}
```

During provisioning, `azd` supplies `AZURE_PRINCIPAL_ID` for the authenticated
identity. This quickstart uses an interactive user login: Bicep grants that user
the **Foundry User** role on the newly created project only. No user object ID is
hard-coded, and no Foundry role is required at subscription scope. The assignment
name is deterministic, so repeated deployments for the same user reuse it.

The role assignment is created before the postprovision hook starts, but RBAC
propagation can take several minutes. If access is initially denied, wait and
check the project again before retrying only the hook:

```bash
azd hooks run postprovision --environment autopilot01
```

Service principal or managed identity provisioning requires adapting the
assignment's `principalType` in [infra/modules/project.bicep](./infra/modules/project.bicep);
the current assignment explicitly targets a user.

### 4. Configure the environment

For the version listed above:

```bash
azd env set AZURE_RESOURCE_GROUP rg-autopilot01-uksouth --environment autopilot01
azd env set AZURE_LOCATION uksouth --environment autopilot01
azd env set AZURE_MODEL_NAME gpt-5.4 --environment autopilot01
azd env set AZURE_MODEL_VERSION 2026-03-05 --environment autopilot01
```

Set both model variables before provisioning: a different model name does not
automatically select a compatible version. These values persist in the
`autopilot01` environment even if provisioning is interrupted.

Preparation is now complete. When ready to provision (see Quick Start below),
name the environment explicitly:

```bash
azd provision --environment autopilot01
```

---

> A minimal example of deploying a Foundry Autopilot agent with Azure Developer CLI
> Taken from:
> - [Quickstart: Build your first autopilot](https://learn.microsoft.com/en-us/azure/foundry/agents/how-to/agent-365)
> - [Autopilot agent sample (Python)](https://github.com/microsoft-foundry/foundry-samples/tree/main/samples/python/foundry-autopilot-agent)

> Cloned with:
```
git clone git@github.com:microsoft-foundry/foundry-samples.git

mv foundry-samples/samples/python/foundry-autopilot-agent/ ./git_repos/

PROJECT="$(basename "$PWD")" &&
git init . -q -b main &&
git config --local user.email "mauro.minella@microsoft.com" &&
git config --local user.name "Mauro Minella" &&
git add . &&
git commit -m "first commit" &&
gh repo create "$PROJECT" --public --source . --push \
  --description "Sample project to test capabilities."
```
---

## 📋 Prerequisites

**Note:** You must be enrolled in the [Frontier preview program](https://adoption.microsoft.com/en-us/copilot/frontier-program/) to publish a Foundry agent as Autopilot.

Ensure you have the following installed:

| Requirement | Description |
|-------------|-------------|
| [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) | Azure authentication and role management |
| [Azure Developer CLI 1.27.1+](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd) | Infrastructure and Toolbox deployment tool |
| [Python 3.11+](https://www.python.org/downloads/) | Agent runtime (built and packaged inside the Docker image) |

### 🔐 Required Permissions

- **Owner** role on the Azure subscription
- **Foundry User** role on the Foundry project is assigned by Bicep to the
  signed-in provisioning user; allow time for RBAC propagation before using
  agents and Toolbox
- Access to a Microsoft 365 administrator who can approve and activate the agent blueprint

---

## 🚀 Quick Start

### Step 1: Authenticate

Log in to your Azure tenant with Azure CLI and Azure Developer CLI:

```powershell
# Log in to Azure CLI
az login --tenant <tenant-id>

# Log in to Azure Developer CLI
azd auth login --tenant-id <tenant-id>
```

### Step 2: Deploy Everything

> **📍 Region availability:** This sample uses [Foundry hosted agents](https://learn.microsoft.com/en-us/azure/foundry/agents/quickstarts/quickstart-hosted-agent?pivots=azd). Your Foundry account and other resources must be in a region where hosted agents are available. At the time of writing, supported regions are:
>
> Australia East, Brazil South, Canada Central, Canada East, East US, East US 2, France Central, Germany West Central, Italy North, Japan East, Korea Central, North Central US, Norway East, Poland Central, South Africa North, South Central US, South India, Southeast Asia, Spain Central, Sweden Central, Switzerland North, UAE North, UK South, West Central US, West US, West US 3.

#### Optional: Customize Your Agent

Before deploying, you can customize:
- **Agent instructions:** [agent.py](./src/hello_world_a365_agent/agent.py) (the `AGENT_PROMPT` constant on `FoundryDigitalWorkerAgent`)
- **MCP tools:** [ToolingManifest.json](./src/hello_world_a365_agent/ToolingManifest.json) - [Learn more](https://learn.microsoft.com/en-us/microsoft-agent-365/tooling-servers-overview)
- **Foundry Toolbox:** [toolbox.yaml](./toolbox.yaml), which provides web search and code interpreter tools through one managed MCP endpoint

#### Deploy

Complete the Preparation section above first, then provision its environment:

```powershell
azd env set PUBLIC_NETWORK_ACCESS Enabled --environment autopilot01
azd provision --environment autopilot01
```

Provisioning creates the `foundry-autopilot-tools` Toolbox, stores its stable
consumer endpoint in `TOOLBOX_ENDPOINT`, and injects that endpoint into the
hosted agent container. The agent authenticates to the Toolbox with its managed
identity. The existing Microsoft 365 MCP tools continue to use the signed-in
user's delegated token.

After deployment completes, inspect your resource values:

```powershell
azd env get-values --environment autopilot01
```

### Optional: Enable the Azure DevOps remote MCP server

The Azure DevOps MCP server is disabled unless an organization is configured. Before
provisioning, set the organization name without the `https://dev.azure.com/` prefix:

```powershell
azd env set AZURE_DEVOPS_ORGANIZATION <organization-name> --environment autopilot01
```

The agent requests a delegated token for
`https://mcp.dev.azure.com/.default`. The agent blueprint's Entra application must
have the `Ado.Mcp.Tools` delegated permission for resource application
`2a72489c-aab2-4b65-b93a-a91edccf33b8`, and the signed-in user must have access to
the Azure DevOps organization.

### Step 3: Tenant Admin Approves the Agent in Microsoft Admin Center

1. Navigate to the [Microsoft 365 admin center](https://admin.cloud.microsoft/?#/agents/all/requested)
2. Under **Requests**, locate your **agent blueprint**:
   ![Microsoft 365 admin center showing an agent blueprint request](image.png)

3. Click the **Approve request and activate** button to approve the blueprint:
   ![Screenshot of the agent blueprint approval dialog with the 'Approve request and activate' button highlighted](image-1.png)

### Step 4: Create Agent Instances

1. In Microsoft Teams, navigate to **Apps** → **Agents for your team**
2. Find your agent blueprint and create an instance:
   ![Screenshot of Microsoft Teams showing the 'Agents for your team' section with an agent listed](image-4.png)

---

## 🏗️ Architecture Overview

This deployment orchestrates five key components to create a fully functional Autopilot agent:

### 1️⃣ Creating a Foundry Project

Creates a Foundry project configured to support hosted agents with appropriate permissions on an Azure Container Registry for building and storing Docker images.

📚 [Learn more about prerequisites](https://github.com/microsoft/container_agents_docs?tab=readme-ov-file#11---prerequisites)

### 2️⃣ Building a Hosted Agent Docker Image

Compiles the Python sample into a Docker container and registers it as a hosted agent with the Foundry project.

📚 [Learn more about building agents](https://github.com/microsoft/container_agents_docs?tab=readme-ov-file#14---build-agent-image)

### 3️⃣ Creating the Agent

Creates the hosted agent using the Docker image above.

📚 [Learn more about agent deployment](https://github.com/microsoft/container_agents_docs?tab=readme-ov-file#step-2-deploy-agent)

### 4️⃣ Creating a Foundry Toolbox

Creates `foundry-autopilot-tools` with web search and code interpreter tools,
then stores its consumer endpoint for the hosted agent.

### 5️⃣ Publishing to Your Organization

Publishes the agent to Microsoft 365 via Foundry

### Using Foundry Toolbox

The Toolbox defined in [toolbox.yaml](./toolbox.yaml) exposes two managed tools:

- **Web search** for current public information.
- **Code interpreter** for calculations and data analysis.

Web-search URL annotations are returned as numbered Teams citations. If the
tool returns only plain URLs, the agent converts them to citation references
before sending the response.

For ordinary questions received in Teams, the agent sends the answer through
the current Activity so citation metadata reaches the Teams client. The Teams
MCP server is exposed only when the user explicitly asks to send, post, or
forward a message to a Teams chat or channel.

The agent connects to the Toolbox's unversioned consumer endpoint, so a future
default Toolbox version can be promoted without rebuilding the agent image.
Toolbox is optional when running locally; set `TOOLBOX_ENDPOINT` in
`src/hello_world_a365_agent/.env` to enable it.

---

## 📜 Hosted Agent Logs

If you receive an error, the response will include a `FOUNDRY_AGENT_SESSION_ID`. Use it to stream the hosted agent's session logs:

```bash
eval "$(azd env get-values --environment autopilot01)"
export FOUNDRY_AGENT_SESSION_ID="<session-id-from-error-response>"
ACCESS_TOKEN="$(az account get-access-token --resource https://ai.azure.com --query accessToken -o tsv)"

curl -N \
  -H "Authorization: Bearer $TOKEN" \
  -H "Accept: text/event-stream" \
  -H "Cache-Control: no-cache" \
  -H "Foundry-Features: HostedAgents=V1Preview" \
  "https://$ACCOUNT_NAME.services.ai.azure.com/api/projects/$PROJECT_NAME/agents/$AGENT_NAME/sessions/$FOUNDRY_AGENT_SESSION_ID:logstream?api-version=2025-11-15-preview"
```

The agent sends aiohttp requests, outgoing dependencies, exceptions, Python logs, and GenAI spans to Application Insights. It calls the Responses API through `azure-ai-projects`, whose model-call span includes `gen_ai.operation.name`, `gen_ai.input.messages`, and `gen_ai.output.messages`. The enclosing activity span is named `invoke_agent FoundryDigitalWorker` and includes `gen_ai.operation.name=invoke_agent`, `gen_ai.agent.id`, `microsoft.gen_ai.main_agent.id`, `gen_ai.response.id`, `gen_ai.input.messages`, and `gen_ai.output.messages`. Both agent ID attributes use the `<agentName>:<agentVersion>` format from the Foundry-injected `FOUNDRY_AGENT_NAME` and `FOUNDRY_AGENT_VERSION` environment variables. The `gen_ai.response.id` attribute contains the actual Responses API response ID required by trace-based evaluations. Every exported span includes the `FOUNDRY_PROJECT_ARM_ID` value in the `microsoft.foundry.project.id` custom dimension. Telemetry emitted while `CloudAdapter` processes an activity shares the `/activity/messages` `operation_Id`.

Foundry injects `APPLICATIONINSIGHTS_CONNECTION_STRING` into the hosted container. Set the same environment variable when running locally. GenAI tracing and message-content capture are enabled when Application Insights is configured; set `OTEL_INSTRUMENTATION_GENAI_CAPTURE_MESSAGE_CONTENT=false` before startup when message text must not be recorded.

---

## 📖 Additional Resources

- [Foundry Container Agents Documentation](https://github.com/microsoft/container_agents_docs)
- [Azure Developer CLI Documentation](https://learn.microsoft.com/azure/developer/azure-developer-cli/)
- [Agent Blueprint Configuration](https://dev.teams.microsoft.com/tools/agent-blueprint)

---

## 🤝 Support

For issues or questions, please refer to the official documentation or contact your Azure administrator.

---

## Cleanup

These commands assume that **all Azure resources for this exercise are in a
dedicated resource group**. Do not use them against a shared resource group.
Permanent deletion and purge cannot be undone. Run the Bash commands below in
order, checking each result before continuing.

### 1. Confirm the subscription and list the resources

Replace the subscription placeholder and adjust the names if you used different
values during preparation:

```bash
SUBSCRIPTION_ID="<your-subscription-id>"
RESOURCE_GROUP="rg-autopilot01-uksouth"
FOUNDRY_ACCOUNT="autopilot01acct"
LOG_ANALYTICS_WORKSPACE="autopilot01-logs"
LOCATION="uksouth"

az group show \
  --subscription "$SUBSCRIPTION_ID" \
  --name "$RESOURCE_GROUP" \
  --query "{ResourceGroup:name,Id:id,Location:location}" \
  --output json

az resource list \
  --subscription "$SUBSCRIPTION_ID" \
  --resource-group "$RESOURCE_GROUP" \
  --query "[].{Name:name,ResourceType:type,Location:location}" \
  --output table
```

Confirm that the inventory contains only resources you intend to delete.
If you also want to remove agent identity objects later, record the agent's
blueprint and identity identifiers before deleting its Foundry account.

### 2. Permanently delete Log Analytics before deleting the group

By default, deleting a Log Analytics workspace retains it in soft delete and
reserves its name for 14 days. To start over immediately with the same name,
delete it with `--force true` while the resource group still exists:

```bash
az monitor log-analytics workspace delete \
  --subscription "$SUBSCRIPTION_ID" \
  --resource-group "$RESOURCE_GROUP" \
  --workspace-name "$LOG_ANALYTICS_WORKSPACE" \
  --force true
```

This permanently removes the workspace and its data. Skip this step if the
workspace is not present in the inventory. If it was already soft-deleted,
inspect it with:

```bash
az monitor log-analytics workspace list-deleted-workspaces \
  --subscription "$SUBSCRIPTION_ID" \
  --resource-group "$RESOURCE_GROUP" \
  --output table
```

An already soft-deleted workspace needs recovery before it can be deleted with
`--force true`; deleting the resource group again does not purge it.
See [Delete and recover an Azure Monitor Logs workspace](https://learn.microsoft.com/azure/azure-monitor/logs/delete-workspace).

### 3. Delete the dedicated resource group

This deletes the Foundry account and its projects, agents, and Toolboxes, the
Container Registry and its images, Application Insights, and any other resources
remaining in this group:

```bash
az group delete \
  --subscription "$SUBSCRIPTION_ID" \
  --name "$RESOURCE_GROUP"
```

Confirm the deletion when prompted and wait for the command to finish. Verify
that the group no longer exists; the expected result is `false`:

```bash
az group exists \
  --subscription "$SUBSCRIPTION_ID" \
  --name "$RESOURCE_GROUP"
```

### 4. Check for and purge the soft-deleted Foundry account

Deleting the resource group can leave the Foundry account in soft delete,
preventing immediate reuse of its name or custom subdomain. List matching
deleted accounts:

```bash
az cognitiveservices account list-deleted \
  --subscription "$SUBSCRIPTION_ID" \
  --query "[?name=='${FOUNDRY_ACCOUNT}'].{Name:name,Location:location,Id:id}" \
  --output json
```

If the result is `[]`, there is no matching soft-deleted account. Otherwise,
verify that its ID refers to this exercise's original resource group and its
location matches before permanently purging it:

```bash
az cognitiveservices account purge \
  --subscription "$SUBSCRIPTION_ID" \
  --location "$LOCATION" \
  --resource-group "$RESOURCE_GROUP" \
  --name "$FOUNDRY_ACCOUNT"
```

The original resource group name is required even after the group is deleted.
Repeat the listing to confirm the matching account is gone before reprovisioning.
Do not continue while deletion or purge is still in progress.

### 5. Delete and purge Entra agent identity objects

Azure resource group deletion is **not a complete tenant cleanup**. Agent
identities, blueprint service principals, and blueprint applications have a
separate lifecycle in Microsoft Entra. Delete and purge each confirmed object;
do not assume that deleting one removes the others.

The following commands use **PowerShell 7**, not Bash. Run all blocks in the
same PowerShell session. Use Microsoft Graph authentication with explicit
delegated permissions, not an Azure CLI token. Azure subscription Owner does
not grant Entra directory administration rights. These permissions can require
administrator consent; nonowners need the **Agent ID Administrator** Entra role.
Purge is irreversible and can require administrator assistance even if you own
the objects. Stop on authorization errors; a `403` does not mean an object is
absent.

If the authentication module is not installed, install it once:

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
```

#### Authenticate and inventory active and soft-deleted objects

Replace the placeholders with your tenant ID and the blueprint and agent
**application/client IDs** recorded before deleting the Foundry account.
Application/client IDs and directory object IDs are different concepts; do not
assume they are interchangeable.

```powershell
$ErrorActionPreference = 'Stop'
$TenantId = '<your-tenant-id>'
$BlueprintAppId = '<blueprint-application-client-id>'
$AgentAppId = '<agent-application-client-id>'

Connect-MgGraph -TenantId $TenantId -ContextScope Process `
  -UseDeviceAuthentication -NoWelcome -Scopes @(
    'Application.Read.All'
    'AgentIdentity.DeleteRestore.All'
    'AgentIdentity.ReadWrite.All'
    'AgentIdentityBlueprint.ReadWrite.All'
    'AgentIdentityBlueprintPrincipal.ReadWrite.All'
  )

function Get-CleanupInventory {
  foreach ($collection in @('applications', 'servicePrincipals')) {
    $filter = "appId eq '$BlueprintAppId'"
    if ($collection -eq 'servicePrincipals') {
      $filter += " or appId eq '$AgentAppId'"
    }
    $encodedFilter = [uri]::EscapeDataString($filter)
    foreach ($state in @('Active', 'Deleted')) {
      if ($state -eq 'Active') {
        $path = "beta/$collection"
      } else {
        $type = if ($collection -eq 'applications') { 'application' } else { 'servicePrincipal' }
        $path = "v1.0/directory/deletedItems/microsoft.graph.$type"
      }
      $uri = "https://graph.microsoft.com/${path}?`$filter=$encodedFilter&`$select=id,appId,displayName"
      do {
        $response = Invoke-MgGraphRequest -Method GET -Uri $uri -OutputType PSObject
        if (-not ($response.PSObject.Properties.Name -contains 'value')) {
          throw "Unexpected inventory response for $collection ($state)."
        }
        foreach ($item in $response.value) {
          [pscustomobject]@{
            State = $state
            Collection = $collection
            Id = $item.id
            AppId = $item.appId
            DisplayName = $item.displayName
          }
        }
        $uri = $response.'@odata.nextLink'
      } while ($uri)
    }
  }
}

$inventory = @(Get-CleanupInventory)
$inventory | Format-List
```

Inspect the names, application IDs, and object IDs. Identify exactly the agent
identity service principal, blueprint service principal, and blueprint application
belonging to this exercise. If the inventory is ambiguous, stop rather than
deleting by display name.

#### Delete the confirmed objects

Copy their **directory object IDs** from the inventory into the following block.
The order removes the agent first, then the blueprint principal, then the
blueprint application. Already soft-deleted objects are left for the purge step.

```powershell
$targets = @(
  @{ Id = '<agent-identity-object-id>'; AppId = $AgentAppId; Collection = 'servicePrincipals'; Type = 'agentIdentity' }
  @{ Id = '<blueprint-principal-object-id>'; AppId = $BlueprintAppId; Collection = 'servicePrincipals'; Type = 'agentIdentityBlueprintPrincipal' }
  @{ Id = '<blueprint-application-object-id>'; AppId = $BlueprintAppId; Collection = 'applications'; Type = 'agentIdentityBlueprint' }
)

foreach ($target in $targets) {
  $null = [guid]::Parse($target.Id)
  $matches = @($inventory | Where-Object { $_.Id -eq $target.Id })
  if ($matches.Count -ne 1 -or $matches[0].AppId -ne $target.AppId -or
      $matches[0].Collection -ne $target.Collection) {
    throw "Object ID does not match exactly one inventoried target: $($target.Id)"
  }
}

foreach ($target in $targets) {
  $current = @(Get-CleanupInventory | Where-Object { $_.Id -eq $target.Id -and $_.State -eq 'Active' })
  if ($current.Count -gt 0) {
    $uri = "https://graph.microsoft.com/beta/$($target.Collection)/$($target.Id)/microsoft.graph.$($target.Type)"
    Invoke-MgGraphRequest -Method DELETE -Uri $uri | Out-Null
    Write-Host "Deleted $($target.Type): $($target.Id)"
  }
}
```

#### Permanently purge and verify

Deletion normally retains these objects in the directory recycle bin for
30 days. List them again and purge **only the three approved object IDs**:

```powershell
$inventory = @(Get-CleanupInventory)
$inventory | Format-List

foreach ($target in $targets) {
  if (@($inventory | Where-Object { $_.Id -eq $target.Id -and $_.State -eq 'Active' }).Count -gt 0) {
    throw "Object is still active; wait for deletion before purging: $($target.Id)"
  }
}

foreach ($target in $targets) {
  if (@($inventory | Where-Object { $_.Id -eq $target.Id -and $_.State -eq 'Deleted' }).Count -gt 0) {
    Invoke-MgGraphRequest -Method DELETE `
      -Uri "https://graph.microsoft.com/v1.0/directory/deletedItems/$($target.Id)" | Out-Null
    Write-Host "Purged $($target.Type): $($target.Id)"
  }
}

$remaining = @(Get-CleanupInventory | Where-Object { $_.Id -in $targets.Id })
$remaining | Format-List
if ($remaining.Count -gt 0) {
  throw 'Cleanup is not complete. Recheck the inventory before reprovisioning.'
}
Write-Host 'Verified: the three objects are absent from active and deleted items.'
Disconnect-MgGraph
```

If changes are still propagating, wait and rerun the inventory and verification.
Do not treat an authorization failure or an unfinished deletion as successful
cleanup. See [Delete and restore agent identity objects](https://learn.microsoft.com/entra/agent-id/howto-delete-agent-identity)
and [Permanently delete a directory item](https://learn.microsoft.com/graph/api/directory-deleteditems-delete?view=graph-rest-1.0).

### 6. Check other resources outside the resource group

If you published a blueprint or created Microsoft 365 autopilot instances,
work with your tenant administrator to retire them. Deleting Azure resources
does not remove hired instances.

The local `azd` environment `autopilot01` and project files are intentionally
preserved. You can reuse the configuration for a new deployment after verifying
cleanup; there is no need to delete the local environment to remove Azure resources.
