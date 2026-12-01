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

The setup script checks `azd ai toolbox list --output json` and reuses an existing
Toolbox without changing its default version. It creates a Toolbox only when a
successful inventory confirms the name is absent. Inventory failures stop the
hook rather than being treated as "not found". A project synchronization error
is a Foundry data-plane readiness failure, even if Azure reports the project as
`Succeeded`; it is not proof that the Toolbox is missing. Do not delete resources
or repeatedly rerun provisioning to address that message.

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

**Deleting the resource group is only one part of cleanup.** Use this checklist
for a dedicated exercise resource group, never for a shared deployment.
Deletion and purge are irreversible.

### What did provisioning actually create?

`azd provision` runs both Bicep and a postprovision hook. They create different
objects, at different times:

| Phase in the log | What it creates | How it is removed |
|------------------|-----------------|-------------------|
| Bicep resource deployment | Foundry account/project, model deployment, ACR, monitoring, and Azure managed identities | Steps 2-4 remove the Azure resources. Deleted managed identity records have mandatory Entra retention; see below. |
| `Creating Foundry Toolbox` | A Foundry Toolbox, **not an Entra blueprint** | Delete it explicitly in step 1 while the project is accessible. |
| `Creating Agent Version` | A Foundry agent and its Entra **blueprint application**, **blueprint principal**, and **agent identity** | Delete the Foundry agent in step 1; independently discover, delete, and purge Entra objects in step 5. |
| `Publishing digital worker` / subsequent approval and hiring | Microsoft 365 publication and, if hired, additional instances | Retire these separately in step 6, before deleting their backing identities. |

If agent creation was never reached, this run did not create an agent blueprint
through that step. If creation returned an error, partial objects may still
exist: **inventory is required; the error alone proves neither creation nor
absence**. A successful response contains `blueprint` and `instance_identity`
IDs. Once those objects are permanently purged, a current inventory cannot tell
you whether they existed in the past; use the original logs for that question.

**Important limit on "complete":** Microsoft documents that deleted Azure
managed identity service principals **cannot be manually purged or restored**.
Entra permanently deletes them after **30 days**. Therefore immediate physical
removal of every directory record is not available. These retained records are
not agent blueprints and must not be passed to the Agent ID deletion commands.
See [Are managed identities soft-deleted?](https://learn.microsoft.com/entra/identity/enterprise-apps/delete-recover-faq#are-managed-identities-soft-deleted).

**Where to start:**

- **Resources still exist:** perform the steps in order. If you published or
  hired the agent, perform step 6 first.
- **Resource group and account already deleted/purged:** do not recreate them.
  Start at step 5. Skip Azure commands for resources confirmed absent.
- **Only `Deleted` / `ManagedIdentity` records remain:** step 5 has nothing to
  delete for those records. Record the retention exception, check step 6, and
  use the final checklist below. Do not invent blueprint IDs from their IDs.

The Azure commands in steps 1-4 run in **Bash in WSL**. Step 5 explicitly switches
to **PowerShell 7 inside WSL** and authenticates separately to Microsoft Graph.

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
While the project is still accessible, explicitly remove its Foundry data-plane
objects **before** deleting the account. This avoids relying only on Azure
resource deletion to remove agent/Toolbox records:

```bash
PROJECT_NAME="autopilot01proj"
AGENT_NAME="autopilot01-autopilot-agent"
TOOLBOX_NAME="foundry-autopilot-tools"
PROJECT_ENDPOINT="https://${FOUNDRY_ACCOUNT}.services.ai.azure.com/api/projects/${PROJECT_NAME}"

az rest --method get --resource https://ai.azure.com \
  --url "${PROJECT_ENDPOINT}/agents?api-version=2025-11-15-preview" \
  --headers "Foundry-Features=DigitalWorker=V1Preview"

az rest --method get --resource https://ai.azure.com \
  --url "${PROJECT_ENDPOINT}/toolboxes?api-version=v1"
```

Inspect the inventories. For each of the following objects **only if present**,
delete the exact exercise name:

```bash
az rest --method delete --resource https://ai.azure.com \
  --url "${PROJECT_ENDPOINT}/agents/${AGENT_NAME}?api-version=2025-11-15-preview" \
  --headers "Foundry-Features=DigitalWorker=V1Preview"

az rest --method delete --resource https://ai.azure.com \
  --url "${PROJECT_ENDPOINT}/toolboxes/${TOOLBOX_NAME}?api-version=v1"
```

If agent deletion reports active sessions, stop those sessions first. The
[agent deletion API](https://learn.microsoft.com/azure/foundry/reference/rest/agents-delete-agent)
also supports `force=true`, but use it only if you intend to delete every
session of this exercise's agent. The
[Toolbox deletion API](https://learn.microsoft.com/azure/foundry/reference/rest/delete-toolbox)
removes all versions.

Repeat both inventories and verify the exercise names are absent. Save any
blueprint/identity IDs from earlier agent responses as useful evidence, but
step 5 does **not** require them. An authorization or synchronization error is
not an empty inventory. If the account was already removed and these checks
cannot run, mark data-plane verification as unavailable; do not claim that a
failed request proves the records are gone. Escalate persistent stale records
to Azure support rather than recreating the account just to delete them.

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

This requests deletion of the Foundry account and its projects, the Container
Registry and its images, Application Insights, and any other Azure resources
remaining in this group. Do not treat successful Azure deletion as independent
verification that all Foundry data-plane records or Entra objects are gone:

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

#### 5a. Open the correct shell and sign in

From **Bash in WSL**, start **Linux PowerShell 7**:

```bash
pwsh -NoLogo -NoProfile
```

The prompt becomes `PS ...>`. Run every block in this step in that **same
PowerShell session**, including the helper below. If you previously loaded an
older helper, start a fresh session; this version has no `-Discover` switch.
If `pwsh` is missing, [install PowerShell for your Linux distribution](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-linux).
Windows PowerShell 5.1 is not needed. Windows PowerShell **7** or Cloud Shell
in **PowerShell** mode are alternatives, not extra steps.

If needed, install `Microsoft.Graph.Authentication` in this PowerShell environment
once with `Install-Module Microsoft.Graph.Authentication -Scope CurrentUser`.
Modules and authentication are separate between WSL and Windows.

Replace the tenant placeholder. You can obtain it from the correct Azure CLI
account using `az account show --query tenantId --output tsv` in Bash, or from
the Entra admin center. Use the **account name** as the prefix, not the long
agent display name. No old object IDs or local `azd` environment are required.

```powershell
$ErrorActionPreference = 'Stop'
$TenantId = '<your-tenant-id>'
$DisplayNamePrefix = 'autopilot01acct'

Connect-MgGraph -TenantId $TenantId -ContextScope Process `
  -UseDeviceAuthentication -NoWelcome -Scopes @(
    'Application.Read.All'
    'AgentIdentity.Read.All'
    'AgentIdentityBlueprint.Read.All'
    'AgentIdentityBlueprintPrincipal.Read.All'
  )
```

This is a **separate Graph login**: `az login`, `azd auth login`, or Cloud
Shell's Azure login do not replace it. Open the displayed device-login URL in
your Windows browser, enter its temporary code, and authenticate to the intended
tenant. Return to PowerShell and wait for login to finish.

The scopes can require administrator consent. **Azure subscription Owner is
not Entra Agent ID Administrator.** Nonowners need the appropriate Entra role,
and permanent deletion can require Agent ID Administrator even for an owner.
Stop on `403`, unsupported queries, or any other error: none means "no objects".

#### 5b. Load the inventory helper, then read the result

The helper uses Graph's **type-specific Agent ID collections**, not display
names or an optional `ObjectType` property to guess object types. Managed
identities are listed separately. It reads active and deleted objects and
follows every page. Expand and paste this definition once:

<details>
<summary>PowerShell inventory helper (read-only; paste the whole function)</summary>

```powershell
function Get-CleanupInventory {
  if ([string]::IsNullOrWhiteSpace($DisplayNamePrefix)) {
    throw 'Set the exercise account name as DisplayNamePrefix.'
  }
  $prefix = $DisplayNamePrefix.Replace("'", "''")
  $filter = [uri]::EscapeDataString("startsWith(displayName,'$prefix')")
  $definitions = @(
    @{ Kind = 'AgentIdentity'; Collection = 'servicePrincipals'; Type = 'agentIdentity' }
    @{ Kind = 'BlueprintPrincipal'; Collection = 'servicePrincipals'; Type = 'agentIdentityBlueprintPrincipal' }
    @{ Kind = 'BlueprintApplication'; Collection = 'applications'; Type = 'agentIdentityBlueprint' }
    @{ Kind = 'ManagedIdentity'; Collection = 'servicePrincipals'; Type = 'servicePrincipal' }
  )
  foreach ($definition in $definitions) {
    foreach ($state in @('Active', 'Deleted')) {
      if ($state -eq 'Deleted') {
        $path = "directory/deletedItems/microsoft.graph.$($definition.Type)"
      } elseif ($definition.Kind -eq 'ManagedIdentity') {
        $path = 'servicePrincipals'
      } else {
        $path = "$($definition.Collection)/microsoft.graph.$($definition.Type)"
      }
      $select = 'id,appId,displayName'
      if ($definition.Kind -eq 'ManagedIdentity') { $select += ',servicePrincipalType' }
      $uri = "https://graph.microsoft.com/v1.0/${path}?`$filter=$filter&`$select=$select"
      do {
        $response = Invoke-MgGraphRequest -Method GET -Uri $uri -OutputType PSObject
        if (-not ($response.PSObject.Properties.Name -contains 'value')) {
          throw "Invalid inventory response for $($definition.Kind) ($state)."
        }
        foreach ($item in $response.value) {
          if ($definition.Kind -eq 'ManagedIdentity') {
            if (-not $item.servicePrincipalType) { throw "Missing servicePrincipalType for $($item.id)." }
            if ($item.servicePrincipalType -ne 'ManagedIdentity') { continue }
          }
          [pscustomobject]@{
            Kind = $definition.Kind
            State = $state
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
```

</details>

Now run:

```powershell
$inventory = @(Get-CleanupInventory)
$inventory | Format-Table Kind, State, Id, DisplayName -AutoSize -Wrap
```

**Decide what to do from `Kind` and `State`:**

| Result | What it means | Your next action |
|--------|---------------|------------------|
| `BlueprintApplication` | An Entra blueprint application currently exists, active or in the recycle bin. | Include its `Id` in 5c. |
| `BlueprintPrincipal` | The blueprint's Entra service principal currently exists. It shares the blueprint application's `AppId`. | Include its `Id` in 5c. |
| `AgentIdentity` | An Entra identity for an agent instance currently exists. | Include its `Id` in 5c. |
| Only `ManagedIdentity`, all `Deleted` | Azure account/project identities are already deleted and under mandatory 30-day retention. **There are no matching Agent ID objects in this inventory.** | **Skip 5c. Go to 5d. Do not purge these IDs.** |
| `ManagedIdentity` with `Active` state | An Azure managed identity is still active. | Check its owning Azure resource and complete Azure deletion; do not use the Agent ID purge block. |
| No rows, with every request successful | No matching Agent ID or managed identity objects are currently visible. | Verify tenant/prefix, then skip 5c and go to 5d. |
| Any request fails | Inventory is incomplete. | Stop and resolve the error; do not conclude cleanup succeeded. |

Review the full names before selecting IDs. A prefix can match other exercises
or older installations: select only those you intend to remove. A partial
installation can leave fewer than three objects; multiple installations can
leave more. **There is no requirement to find exactly three.**
`Id` is the directory object ID used for deletion. `AppId` is a client ID, and
the Foundry agent GUID is a third identifier: neither substitutes for `Id`.

#### 5c. Delete and purge only the Agent ID objects you selected

**Skip this entire subsection if no Agent ID objects were found.** Copy the
`Id` column of the confirmed `AgentIdentity`, `BlueprintPrincipal`, and
`BlueprintApplication` rows into the array below, one quoted ID per line.
The code determines the type itself, removes child identities first, and
refuses managed identity IDs. It supports both active and already deleted
objects; do not supply previously purged IDs that are absent from the inventory.

```powershell
$ObjectIds = @(
  '<copy-a-confirmed-directory-object-Id>'
)

Disconnect-MgGraph
Connect-MgGraph -TenantId $TenantId -ContextScope Process `
  -UseDeviceAuthentication -NoWelcome -Scopes @(
    'Application.Read.All'
    'AgentIdentity.DeleteRestore.All'
    'AgentIdentity.ReadWrite.All'
    'AgentIdentityBlueprint.ReadWrite.All'
    'AgentIdentityBlueprintPrincipal.ReadWrite.All'
  )

$inventory = @(Get-CleanupInventory)
$deletePaths = @{
  AgentIdentity = 'servicePrincipals/{0}/microsoft.graph.agentIdentity'
  BlueprintPrincipal = 'servicePrincipals/{0}/microsoft.graph.agentIdentityBlueprintPrincipal'
  BlueprintApplication = 'applications/{0}/microsoft.graph.agentIdentityBlueprint'
}
$targets = @(foreach ($id in ($ObjectIds | Select-Object -Unique)) {
  $null = [guid]::Parse($id)
  $match = @($inventory | Where-Object { $_.Id -eq $id })
  if ($match.Count -ne 1 -or -not $deletePaths.ContainsKey($match[0].Kind)) {
    throw "Not exactly one confirmed Agent ID object: $id. No deletion started."
  }
  $match[0]
})
if ($targets.Count -eq 0) { throw 'No Agent ID objects selected.' }
$targets = @($targets | Sort-Object { switch ($_.Kind) {
  'AgentIdentity' { 0 }; 'BlueprintPrincipal' { 1 }; 'BlueprintApplication' { 2 }
} })

foreach ($target in $targets) {
  $current = @(Get-CleanupInventory | Where-Object { $_.Id -eq $target.Id })
  if (@($current | Where-Object { $_.State -eq 'Active' }).Count -gt 0) {
    $path = $deletePaths[$target.Kind] -f $target.Id
    Invoke-MgGraphRequest -Method DELETE -Uri "https://graph.microsoft.com/v1.0/$path" | Out-Null
    Write-Host "Deleted $($target.Kind): $($target.Id)"
  }
}
$inventory = @(Get-CleanupInventory)
if (@($inventory | Where-Object { $_.Id -in $targets.Id -and $_.State -eq 'Active' }).Count -gt 0) {
  throw 'Deletion has not finished. Wait and re-inventory before attempting purge.'
}
foreach ($target in $targets) {
  if (@($inventory | Where-Object { $_.Id -eq $target.Id -and $_.State -eq 'Deleted' }).Count -gt 0) {
    Invoke-MgGraphRequest -Method DELETE `
      -Uri "https://graph.microsoft.com/v1.0/directory/deletedItems/$($target.Id)" | Out-Null
    Write-Host "Purged $($target.Kind): $($target.Id)"
  }
}
```

Purge is irreversible. If a permission, protection, or synchronization error
occurs, stop; cleanup is not verified. Do not work around the error by deleting
other objects. See [Agent ID deletion](https://learn.microsoft.com/entra/agent-id/howto-delete-agent-identity)
and [permanent directory deletion](https://learn.microsoft.com/graph/api/directory-deleteditems-delete?view=graph-rest-1.0).

#### 5d. Verify what remains, including the mandatory retention exception

Run this even if you skipped 5c:

```powershell
$remaining = @(Get-CleanupInventory)
$remaining | Format-Table Kind, State, Id, DisplayName -AutoSize -Wrap
if (@($remaining | Where-Object { $_.Kind -ne 'ManagedIdentity' }).Count -gt 0) {
  throw 'Agent ID cleanup is incomplete: blueprint/agent objects remain.'
}
if (@($remaining | Where-Object { $_.Kind -eq 'ManagedIdentity' -and $_.State -eq 'Active' }).Count -gt 0) {
  throw 'An Azure managed identity is still active; check its owning resource.'
}
Write-Host "Verified: no matching Agent ID objects or active managed identities. Retained deleted managed identities: $($remaining.Count)."
Disconnect-MgGraph
```

For the earlier example of six `Deleted` / `ManagedIdentity` rows, the expected
result is **zero Agent ID objects, zero active managed identities, six retained
deleted managed identities**. Nothing in that list is a blueprint to delete.
Microsoft, not this script, permanently removes those six records after their
retention expires. Run `exit` to return from PowerShell to Bash.

### 6. Check other resources outside the resource group

**Do this before steps 1-5 if publication or hiring succeeded.** If the hook
never reached publication and no one published manually, this step does not
apply. A failed publish request still requires checking for a partial
publication.

In the [Microsoft 365 admin center](https://admin.cloud.microsoft/), an
authorized administrator should:

1. Open **Agents > All agents**, find this exercise's agent, and check both the
   registry and pending requests.
2. If instances exist, filter **Agent template = Yes**, select the agent, open
   **Instances**, and **Delete** each exercise instance. Remove or reassign
   licenses associated with those instances.
3. Remove the exercise's publication: use **Delete agent** where available,
   then check **Deleted** and **Permanently delete** if that action is supported.
   Reject any remaining exercise submission in **Requests**. Uninstalling or
   blocking alone is not the same as deleting the registry object.
4. Verify no active exercise publication, pending request, or hired instance
   remains. If the required action is unavailable for this agent/tenant, have
   the tenant administrator resolve it; do not mark this part complete.

See [Delete agent instances](https://learn.microsoft.com/microsoft-agent-365/admin/manage-agent-instances#delete-agent-instances)
and [agent lifecycle actions](https://learn.microsoft.com/microsoft-agent-365/admin/agent-actions).
Microsoft documents 30-day retention for deleted instance accounts/data, and
audit logs are retained. The Entra commands in step 5 do not purge Microsoft
365 data or bypass retention policies.

### Final checklist: when can I call cleanup complete?

Check each applicable item; a failed check is **unverified**, not success:

- [ ] Foundry agent and Toolbox removed and their absence verified while the
  project was accessible. If verification is unavailable, this item remains
  **unverified**; escalate suspected stale records rather than checking it off.
- [ ] Dedicated resource group absent (`az group exists` returns `false`).
- [ ] Matching soft-deleted Foundry account absent (`list-deleted` returns `[]`
  for that account).
- [ ] Log Analytics workspace permanently deleted, not merely soft-deleted.
  If it was already soft-deleted, use the recovery-and-force-delete procedure
  linked in step 2; do not leave it unaccounted for.
- [ ] Step 5d finds **zero** blueprint applications, blueprint principals, and
  agent identities, both active and deleted, for the confirmed exercise scope.
- [ ] Step 5d finds **zero active** managed identities for that scope.
- [ ] Any Microsoft 365 publication/instances removed or confirmed never
  created, with applicable service retention documented.

**Operational cleanup** means the applicable checks passed and only documented
service retention remains. **Immediate zero-record cleanup** is not possible
while Entra's deleted managed identities or Microsoft 365's mandatory retained
data remain. Do not describe those two outcomes as equivalent, and do not
interpret a name-prefix search as proof about unrelated names or another tenant.

The local `azd` environment `autopilot01` and project files are intentionally
preserved. You can reuse the configuration for a new deployment after verifying
cleanup; there is no need to delete the local environment to remove Azure
resources. Deleting a local folder neither deletes cloud objects nor proves
their absence.
