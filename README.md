# Aquarius Timeseries Capture (AQTS) Database Setup

[![Build Status](https://travis-ci.com/usgs/aqts-capture-db.svg?branch=master)](https://travis-ci.com/usgs/aqts-capture-db)

This repository contains Liquibase scripts for creating the Aquarius Timeseries database.

## Docker
Also included are Docker Compose scripts to:
* Create PostgreSQL and Liquibase containers for testing the scripts.
* Create a continuous integration PostgreSQL database container.

### Docker Network
A named Docker Network is required for local running of the containers. Creating this network facilitates other local container access to the database without having to maintain a massive Docker Compose 
script encompassing all of the required pieces. The name of this network is provided by the __LOCAL_NETWORK_NAME__ environment variable. The following is a sample command for creating your own local network. In this example the name is aqts_capture and the IP addresses will be 172.26.0.x.

```
docker network create --subnet=172.26.0.0/16 aqts_capture
```

### Environment variables
To use the Docker Compose scripts, copy the local-development template and adjust its values as needed:

```
cp .env.example .env
```

The values in `.env.example` are disposable local-development defaults only. Do not use them for shared or production databases. The `.env` file is ignored by Git.

#### Environment variable definitions

* **POSTGRES_PASSWORD** - Password for the postgres user.

* **AQTS_DATABASE_ADDRESS** - Host name or IP address of the PostgreSQL database.
* **AQTS_DATABASE_NAME** - Name of the PostgreSQL database to create for containing the schema.
* **AQTS_DB_OWNER_USERNAME** - Role which will own the database.
* **AQTS_DB_OWNER_PASSWORD** - Password for the **AQTS_DB_OWNER_USERNAME** role.

* **AQTS_SCHEMA_NAME** - Name of the Schema which will contain the database objects.
* **AQTS_SCHEMA_OWNER_USERNAME** - Role which will own the schema and related objects.
* **AQTS_SCHEMA_OWNER_PASSWORD** - Password for the **AQTS_SCHEMA_OWNER_USERNAME** role.

* **LOCAL_NETWORK_NAME** - The name of the local Docker Network you have created for using these images/containers.

* **DB_IPV4** - The IP address in your Docker Network you would like assigned to the database container used for testing the Liquibase scripts.
* **DB_PORT** - The localhost port on which to expose the script testing database container.
* **DB_CI_IPV4** - The IP address in your Docker Network you would like assigned to the database container for the CI database.
* **DB_CI_PORT** - The localhost port on which to expose the CI database container.
* **LIQUIBASE_IPV4** - The IP address you would like assigned to the Liquibase runner container.

* **LIQUIBASE_VERSION** - The version of Liquibase to install.
* **JDBC_JAR** - The jdbc driver to install.

### Testing Liquibase scripts
Create the Docker network once, then test the Liquibase scripts by starting the database and Liquibase containers:

```
docker network create --subnet=172.26.0.0/16 aqts_capture
docker-compose up -d db
docker-compose up liquibase
```

The local file system is mounted into the liquibase container. This allows you to change the liquibase and shell scripts and run the changes by just re-launching the liquibase container. Note that all standard Liquibase caveats apply.

The postgres database will be available on your localhost's port DB_PORT, allowing for visual inspection of the results.

### IDE MCP configuration

The workspace includes OAuth-based AQTS MCP connection settings for VS Code in `.vscode/mcp.json` and Theia in `.theia/settings.json`. Both point to `https://alprojects.duckdns.org/mcp`; credentials are not stored in the repository. Theia uses OAuth 2.1 with dynamic client registration and stores authorization in its credential store. Start `aqts-mediator` from Theia's MCP configuration or command palette and complete the browser sign-in when prompted.

The AQTS control-plane endpoints are separate from the MCP server. If they return `404`, status synchronization and worker enrollment are unavailable until the server exposes those routes; the IDE MCP configuration alone does not publish worker state.

Run `scripts/aqts-platform-check.sh` or the VS Code task **AQTS: Check platform readiness** to check IDE configuration, public OAuth metadata, the unauthenticated MCP transport, federation route availability, and local Compose validity. The check never exchanges OAuth credentials. A `401` from the MCP endpoint before IDE sign-in is expected; `404` on federation routes means the current service deployment does not expose those control APIs.

In Theia, enable AI features if they are disabled, then start `aqts-mediator` from the MCP Configuration view and complete the OAuth prompt in the browser. Theia stores authorization in its credential store. In VS Code, open the workspace MCP servers view and start `aqts-mediator`; complete the IDE-managed OAuth authorization if prompted. Do not copy tokens into `.vscode/mcp.json`, `.theia/settings.json`, `.mcp.json`, or `.env`.

The project Git remote is the `usgs/aqts-capture-db` repository. Changes remain local until reviewed and pushed through the normal Git workflow; this workspace does not automatically publish database changes or alter the remote domain.

### Windows and Theia synchronization

On Windows, install Git and, for Docker validation, Docker Desktop. Clone or synchronize the personal fork with the PowerShell bootstrap:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\windows-sync.ps1
```

The script uses `%USERPROFILE%\aqts-capture-db` by default. A custom location or fork can be supplied:

```powershell
.\scripts\windows-sync.ps1 -Workspace "C:\workspaces\aqts-capture-db" -Fork "your-user/aqts-capture-db"
```

It configures `origin` for the personal fork and `upstream` for `usgs/aqts-capture-db`, fetches both remotes, and fast-forwards `master` from the personal fork. It stops before syncing if the worktree has uncommitted changes; upstream commits are fetched but are not merged automatically. The script creates a local `.env` from `.env.example`, validates OAuth discovery and the MCP transport, and validates Docker Compose when Docker is available. No credentials or OAuth tokens are written by the script.

Open the synchronized directory in Theia, enable AI features, open MCP Configuration or the Command Palette, start `aqts-mediator`, and complete the browser sign-in. Theia stores the authorization in its credential store. Federation control-plane routes must expose `/all-chat-control.json`, `/api/health`, `/worker_exchange`, and `/api/ports`; the MCP configuration alone does not enable those routes.
