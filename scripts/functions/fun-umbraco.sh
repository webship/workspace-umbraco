#!/usr/bin/env bash

# Umbraco for the Webship Workspace: build a site with `dotnet new umbraco` from the official templates (with the
# official starter kit, installed unattended on SQLite), make its default accounts through its own Management API, run
# `dotnet` for it, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install umbraco` in core/scripts/plugins/umbraco/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default), never on the host: the .NET SDK is copied
# from its official image into the project's web image; the site is made with `dotnet new umbraco`, published and run
# in the Production environment by the web container, with the router of the container tool sending the project's
# address to its port. NuGet keeps its downloads in the project (.nuget/). No public domain, no hosted service, no
# account anywhere.
#
# DDEV has no project type for Umbraco, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.umbraco.yaml, written by the builder: the daemon of the site, its port, its settings),
# and four names are the ones the core's tools look for:
#   set_umbraco_users          the default accounts                              (cmd-tools-add-users.sh <project> umbraco)
#   add_umbraco_users          make them through the site's Management API       (the same tool, and --add-users of the builder)
#   cancel_umbraco_users       delete them again                                 (cmd-tools-cancel-users.sh <project> umbraco)
#   testing_configure_umbraco  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack an Umbraco site is tested with, and the release line it is required at.
readonly UMBRACO_STEPS_PACKAGE='@webship-js/umbraco-steps';
readonly UMBRACO_STEPS_VERSION='^2.0.0';

# The release of the official templates the builder makes a site at when none is asked for (the current one; the
# builder takes a 19.x release), where the project lives in the web container, the port the site listens on,
# and the memory cap of the web container (the SDK's build and the site).
readonly UMBRACO_DEFAULT_VERSION='19.0.0';
readonly UMBRACO_ROOT='/var/www/html';
readonly UMBRACO_PORT='5000';
readonly UMBRACO_MEMORY='1536m';

# The default accounts, the ones a scenario logs in as: each logs in to the back office with its email address.
# Accounts are configuration: administrator is the account of the unattended install, editor and writer are made
# through the site's Management API (with the member member@example.com in the member group Subscribers); a test
# suite never creates or deletes one. The user group is part of the list.
function set_umbraco_users() {
  users=(administrator editor writer);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Administrators' ;
  user_editor_role='Editors' ;
  user_writer_role='Writers' ;
}

# Is this folder an Umbraco site of this plugin? The builder leaves .ddev/config.umbraco.yaml in it.
function umbraco_is_project() {
  [ -f "$1/.ddev/config.umbraco.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function umbraco_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! umbraco_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not an Umbraco site of this plugin (it has no .ddev/config.umbraco.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The .NET project name of a project's site (its .csproj).
function umbraco_app_name() {
  local csproj ;
  csproj="$(ls "${1:-.}"/app/*.csproj 2>/dev/null | head -n 1)" ;
  basename "${csproj:-Site.csproj}" .csproj ;
}

# Is the site of a project installed (built with --install: the unattended install and the starter kit)?
function umbraco_is_installed() {
  grep -q 'InstallUnattended=true' "${1:-.}/.ddev/config.umbraco.yaml" 2>/dev/null ;
}

# The namespace of a site made for a project: its name in Pascal case, letters and digits only (my-site: MySite).
function umbraco_namespace() {
  local name="$1" part out='' ;
  IFS='-' read -ra parts <<< "${name}" ;
  for part in "${parts[@]}" ; do
    [ -n "${part}" ] && out="${out}$(printf '%s' "${part:0:1}" | tr '[:lower:]' '[:upper:]')${part:1}" ;
  done
  [[ "${out}" =~ ^[A-Za-z] ]] || out="Site${out}" ;
  printf '%s' "${out}" ;
}

# The .NET release of the SDK a release of the templates needs: 11.0 for 19.
function umbraco_dotnet_version() {
  case "${1%%.*}" in
    *) echo '11.0' ;;
  esac
}

# What the container tool is told about the site: the router sends ports 80 and 443 of the project's address to the
# site's port, the web container runs the published site as a daemon once it is ready (.app-ready), in the Production
# environment, behind the router's HTTPS (its forwarded headers read), with its SQLite database in data/; NuGet keeps
# its downloads in the project. With the install, the site installs itself unattended, its first account read from
# data/install.env (removed once it is installed). This file is also the plugin's claim on the project. The .NET SDK
# goes into the web image, and the web container gets a memory cap.
function umbraco_write_ddev_config() {
  local project_path="$1" dotnet_version="$2" app_name="$3" base_url="$4" install="$5" ;
  mkdir -p "${project_path}/.ddev/web-build" || return 1 ;
  cat > "${project_path}/.ddev/config.umbraco.yaml" <<YAMLEOF
# Umbraco in this project, and the claim of the workspace's Umbraco plugin on it. Written by the Umbraco builder of the
# workspace; build again rather than editing by hand. The web container serves no files of its own: the router sends
# ports 80 and 443 of the project's address to the site, which the web container runs as a daemon once it is published
# (.app-ready), in the Production environment, behind the router's HTTPS. The site keeps its SQLite database in data/,
# and NuGet keeps its downloads in the project (.nuget/).
web_extra_exposed_ports:
  - name: umbraco
    container_port: ${UMBRACO_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: umbraco
    command: "bash -c 'while [ ! -f ${UMBRACO_ROOT}/.app-ready ]; do sleep 2; done; if [ -f ${UMBRACO_ROOT}/data/install.env ]; then set -a; . ${UMBRACO_ROOT}/data/install.env; set +a; fi; cd ${UMBRACO_ROOT}/publish && exec dotnet ${app_name}.dll'"
    directory: ${UMBRACO_ROOT}
web_environment:
  - ASPNETCORE_ENVIRONMENT=Production
  - ASPNETCORE_HTTP_PORTS=${UMBRACO_PORT}
  - ASPNETCORE_FORWARDEDHEADERS_ENABLED=true
  - ConnectionStrings__umbracoDbDSN=Data Source=${UMBRACO_ROOT}/data/Umbraco.sqlite.db;Cache=Shared;Foreign Keys=True;Pooling=True
  - ConnectionStrings__umbracoDbDSN_ProviderName=Microsoft.Data.Sqlite
  - Umbraco__CMS__Global__InstallMissingDatabase=${install}
  - Umbraco__CMS__Unattended__InstallUnattended=${install}
  - Umbraco__CMS__Unattended__UpgradeUnattended=true
  - Umbraco__CMS__WebRouting__UmbracoApplicationUrl=${base_url}
  - NUGET_PACKAGES=${UMBRACO_ROOT}/.nuget/packages
  - DOTNET_CLI_TELEMETRY_OPTOUT=1
  - DOTNET_NOLOGO=1
  - DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.umbraco-memory.yaml" <<YAMLEOF
# The memory cap of the web container (the SDK's build and the site). Written by the Umbraco builder of the workspace.
services:
  web:
    mem_limit: ${UMBRACO_MEMORY}
YAMLEOF
  cat > "${project_path}/.ddev/web-build/Dockerfile.umbraco" <<DOCKEREOF
# The .NET SDK of the site (${dotnet_version}), copied from its official image. Written by the Umbraco builder of the
# workspace.
COPY --from=mcr.microsoft.com/dotnet/sdk:${dotnet_version} /usr/share/dotnet /usr/share/dotnet
ENV DOTNET_ROOT=/usr/share/dotnet DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
RUN ln -sf /usr/share/dotnet/dotnet /usr/local/bin/dotnet && dotnet --list-sdks
DOCKEREOF
}

# Run a `dotnet` command in the web container, in a folder of the project (the site's by default).
function umbraco_dotnet() {
  local dir="${UMBRACO_ROOT}/app" ;
  if [ "$1" == '--in' ] ; then dir="$2" ; shift 2 ; fi
  ddev exec -d "${dir}" "dotnet $*" < /dev/null ;
}

# Publish the site (Release) where the daemon runs it.
function umbraco_publish() {
  umbraco_dotnet "publish -c Release -o ${UMBRACO_ROOT}/publish -nologo" ;
}

# Restart the site's daemon in the web container.
function umbraco_restart() {
  ddev exec "supervisorctl restart webextradaemons:umbraco" < /dev/null > /dev/null ;
}

# Wait until the site answers its home page (from inside the web container): 200 once it is installed, or the
# installer's redirect when it is not.
function umbraco_wait() {
  local attempt code ;
  for attempt in $(seq 1 180) ; do
    code="$(ddev exec "curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:${UMBRACO_PORT}/" < /dev/null 2>/dev/null | tr -d '\r')" ;
    case "${code}" in 200|302) return 0 ;; esac
    sleep 2 ;
  done
  echo "The site did not come up; the end of the web container's log:" ;
  ddev logs --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own Management API, signed in as the installer's account (the password on standard input, never on a
# command line), by the site script run in the web container: `accounts`, `cancel` or `counts`.
function umbraco_site_api() {
  local command="$1" base_url password ;
  base_url="$(sed -n 's/^  - Umbraco__CMS__WebRouting__UmbracoApplicationUrl=//p' .ddev/config.umbraco.yaml)" ;
  if [ ! -f "${WORKSPACE_SCRIPTS}/plugins/umbraco/umbraco-site.py" ] ; then
    echo "umbraco-site.py is not in ${WORKSPACE_SCRIPTS}/plugins/umbraco: install the plugin (plugins.sh --install umbraco)." ;
    return 1 ;
  fi
  cp "${WORKSPACE_SCRIPTS}/plugins/umbraco/umbraco-site.py" .ddev/umbraco-site.py || return 1 ;
  set_umbraco_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "python3 ${UMBRACO_ROOT}/.ddev/umbraco-site.py ${command} http://127.0.0.1:${UMBRACO_PORT} ${base_url}" ;
}

# The release of the site and the SDK it runs on, as the project says them.
function umbraco_versions() {
  local version sdk ;
  version="$(sed -n 's/.*Include="Umbraco.Cms" Version="\([^"]*\)".*/\1/p' app/*.csproj app/Directory.Packages.props 2>/dev/null | head -n 1)" ;
  sdk="$(ddev exec "dotnet --version" < /dev/null 2>/dev/null | tr -d '\r')" ;
  echo "Umbraco ${version:-(unknown)} (SDK ${sdk:-unknown})" ;
}

# Build an Umbraco site from nothing: the project, the .NET SDK in its web image, the site made with `dotnet new
# umbraco` from the official templates on SQLite; with --install the official starter kit and the unattended install
# (the administrator account), with --add-users the other default accounts and the member; then the site published
# and started.
function umbraco_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${UMBRACO_VERSION:-${UMBRACO_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local app_name dotnet_version install='false' ;

  if ! [[ "${version}" =~ ^19\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--umbraco-version takes a 19.x release of the official templates (19.0.0 by default), not ${version}: the 17.x long-term-support line signs in to its Management API with tokens, which the accounts step does not do yet. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are made once the site is installed." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its container take it). Nothing was changed." ;
    exit 1 ;
  fi
  dotnet_version="$(umbraco_dotnet_version "${version}")" ;
  app_name="$(umbraco_namespace "${PROJECT_NAME}")" ;
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/app" "${PROJECT_NAME}/data" ;
  cd "${project_path}" || exit 1 ;

  # A generic project: the web container runs the site as a daemon and the router sends the project's address to its
  # port; no database of the container tool's own (the site keeps its data in SQLite), the Node.js of the workspace
  # rule for a test suite run in the web container.
  ddev config --project-type=generic --webserver-type=generic --docroot=app --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  umbraco_write_ddev_config "${project_path}" "${dotnet_version}" "${app_name}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the .NET SDK's image (mcr.microsoft.com/dotnet/sdk:${dotnet_version}) is about 900 MB the first time." ;
  ddev_up start -y < /dev/null || exit 1 ;

  echo "Installing the official templates (Umbraco.Templates ${version})." ;
  umbraco_dotnet --in "${UMBRACO_ROOT}" "new install Umbraco.Templates::${version} --force" || { echo "The templates could not be installed." ; exit 1 ; } ;
  local starter='' ;
  [ "${INSTALL}" == 'yes' ] && starter='--starter-kit Umbraco.TheStarterKit' ;
  echo "Making the site with dotnet new umbraco${starter:+ and the official starter kit} (the first run downloads its packages into .nuget/)." ;
  umbraco_dotnet --in "${UMBRACO_ROOT}" "new umbraco -o app -n ${app_name} ${starter} --development-database-type SQLite --telemetry-level Minimal --no-restore --force" || { echo "dotnet new made no site." ; exit 1 ; } ;
  if [ "${INSTALL}" == 'yes' ] ; then
    # The starter kit at the site's own major release: the templates of 19.0.0 name the starter kit 18.0.0, which
    # cannot go with 19.
    local starter_version="${version%%.*}.0.0" ;
    sed -i "s|<PackageVersion Include=\"Umbraco.TheStarterKit\" Version=\"[^\"]*\"|<PackageVersion Include=\"Umbraco.TheStarterKit\" Version=\"${starter_version}\"|" app/Directory.Packages.props 2>/dev/null ;
    sed -i "s|<PackageReference Include=\"Umbraco.TheStarterKit\" Version=\"[^\"]*\"|<PackageReference Include=\"Umbraco.TheStarterKit\" Version=\"${starter_version}\"|" app/*.csproj 2>/dev/null ;
  fi

  echo "Publishing the site (Release)." ;
  umbraco_publish || { echo "The site could not be published." ; exit 1 ; } ;

  if [ "${INSTALL}" == 'yes' ] ; then
    # The unattended install: the first account, read by the site's daemon from a file only the project's user reads,
    # removed once the site is installed.
    set_umbraco_users ;
    ( umask 077 ; printf 'Umbraco__CMS__Unattended__UnattendedUserName=Administrator\nUmbraco__CMS__Unattended__UnattendedUserEmail=%s\nUmbraco__CMS__Unattended__UnattendedUserPassword=%s\n' "${user_administrator_mail}" "${user_administrator_password}" > data/install.env ) ;
  fi
  touch .app-ready ;
  echo "Waiting for the site${starter:+ (it installs itself and its starter kit)}." ;
  umbraco_wait || { rm -f data/install.env ; exit 1 ; } ;
  rm -f data/install.env ;

  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts through the site's Management API." ;
    umbraco_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(umbraco_versions), at ${base_url}." ;
  echo "The back office: ${base_url}/umbraco" ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (Administrators), editor (Editors), writer (Writers), each @example.com with the workspace's shared password, and the member member@example.com (Subscribers)." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The account of the install: administrator@example.com with the workspace's shared password; add the others with cmd-tools-umbraco-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The template as it is (built without --install): open ${base_url}/umbraco to install it in the browser." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}/umbraco" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's Management API (an account that is there already gets its password, its
# group and its state back), with the member group Subscribers and the member member@example.com.
function add_umbraco_users() {
  umbraco_enter_project || return 1 ;
  if ! umbraco_is_installed ; then
    echo "${PROJECT_NAME} is not installed (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "     User group: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  umbraco_wait > /dev/null && umbraco_site_api accounts || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Delete the default accounts and the member through the site's Management API (the account of the install stays: the
# site needs an administrator).
function cancel_umbraco_users() {
  umbraco_enter_project || return 1 ;
  if ! umbraco_is_installed ; then
    echo "${PROJECT_NAME} is not installed (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    [ "${user}" == 'administrator' ] && continue ;
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  umbraco_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-umbraco-cli.sh does: the first of --dotnet, --rebuild, --restart, --logs, --counts, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function umbraco_cli_tool() {
  trim_project_name ;
  umbraco_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${DOTNET}" == '_none_' ] ; then
    umbraco_dotnet "${DOTNET}" ;
    exit $? ;
  fi

  if [ "${REBUILD}" == 'yes' ] ; then
    umbraco_publish || exit 1 ;
    umbraco_restart && umbraco_wait || exit 1 ;
    echo "${PROJECT_NAME} is published again and running: $(umbraco_versions)." ;
  elif [ "${RESTART}" == 'yes' ] ; then
    umbraco_restart && umbraco_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(umbraco_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs --tail 200 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    umbraco_site_api counts ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_umbraco_users ;
    add_umbraco_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_umbraco_users ;
    cancel_umbraco_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: the site $(umbraco_app_name .), $(umbraco_versions), in Production" ;
    echo "  the site:         https://${PROJECT_NAME}.ddev.site" ;
    echo "  the back office:  https://${PROJECT_NAME}.ddev.site/umbraco" ;
    if umbraco_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (Administrators), editor (Editors), writer (Writers); the member member@example.com (Subscribers)" ;
      echo "  (cmd-tools-umbraco-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the template as it is (built without --install): no default accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an Umbraco site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up, the
# browser messages the pack's scenarios turn off, and the users registry of the default accounts (a handle a scenario
# reads, mapped to an account), and writes a first feature when the project has none of its own. Every part is skipped
# when it is already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_umbraco() {
  local project_path="$1";
  umbraco_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Umbraco: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Umbraco step pack (${UMBRACO_STEPS_PACKAGE} ${UMBRACO_STEPS_VERSION}).";
  set_umbraco_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${UMBRACO_STEPS_PACKAGE}" "${UMBRACO_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made (documents, media, members), through the site's Management API.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
    print('  cucumber.js: the manager account of the clean-up')
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// The browser logs every refused request (a refused login, the back office asking who is logged in): the scenarios of the step pack that meet one carry @js-off.",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the back office (the default accounts:",
        pad + "// cmd-tools-umbraco-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, mail, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/umbraco/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, the accounts and a published page" ;
  fi

  # The scenarios log in as the default accounts: make sure an installed site has them, once it answers again
  # (installing the webship-js add-on restarts the project, and the site with it).
  if umbraco_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && umbraco_wait > /dev/null 2>&1 && umbraco_site_api accounts > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}, and the member)" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} is the template as it is (built without --install): it has no default accounts, so the scenarios of tests/features/site.feature do not apply." ;
  fi
}
