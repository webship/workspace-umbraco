#!/usr/bin/env bash

# workspace-name: Umbraco (the official templates and starter kit, on SQLite)

# Installed by the Umbraco plugin (plugins.sh --install umbraco); __WORKSPACE__ is the workspace it was installed into.
#
# Build an Umbraco site in a container: a site made with `dotnet new umbraco` from the official templates, at the
# current release (or a 17.x release of the long-term-support line), on SQLite, published and run in the Production
# environment by the web container at https://<name>.ddev.site, its back office at /umbraco. With --install the site
# gets the official starter kit and installs itself unattended (the administrator account); with --add-users also the
# other default accounts (editor, writer) and a member.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="umbraco";
distribution_title="Umbraco";
distribution_webroot="app";

ARGPARSE_DESCRIPTION="Build an ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/umbraco/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/umbraco/args/arg-umbraco.sh || exit 1 ;

shift $#;

umbraco_build ;
