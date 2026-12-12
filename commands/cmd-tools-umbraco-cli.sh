#!/usr/bin/env bash

# Installed by the Umbraco plugin (plugins.sh --install umbraco); __WORKSPACE__ is the workspace it was installed into.
#
# `dotnet` and the run of one Umbraco site of this workspace, in its web container: say what the site is, run a dotnet
# command for it, publish it again, restart it, show its log, say what it holds, add or cancel the default accounts.
# Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="umbraco";

ARGPARSE_DESCRIPTION="Run dotnet for an Umbraco site of __WORKSPACE__: status, a dotnet command, a new publish, a restart, its log, what it holds, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/umbraco/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/umbraco/args/arg-umbraco-cli.sh || exit 1 ;

shift $#;

umbraco_cli_tool ;
