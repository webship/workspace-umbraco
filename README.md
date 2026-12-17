# @webship.co/workspace-umbraco

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-umbraco) · [GitHub](https://github.com/webship/workspace-umbraco) · [Issues](https://github.com/webship/workspace-umbraco/issues) · [Releases](https://github.com/webship/workspace-umbraco/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Umbraco for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
Umbraco site in containers (a site made with `dotnet new umbraco` from the official templates, at the current release
(the 19.x line), with the official starter kit, installed unattended on SQLite, published and run in
the Production environment with the .NET SDK of its official image), a tool that runs `dotnet` for the site, the
default accounts made through the site's own Management API, the
[Umbraco step pack](https://github.com/webship/umbraco-steps) wired into the workspace's testing setup, and its AI
items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): an Umbraco site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.umbraco.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
ASP.NET Core plugin runs its app: a generic project whose web container runs the site as a daemon, with the router of
the container tool sending the project's address to the site's port.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-umbraco --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate umbraco --with-needs                        # plugins.umbraco in settings.yml
bash core/scripts/plugins.sh --install umbraco                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure umbraco                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require umbraco --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove umbraco` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-umbraco-project.sh`, `cmd-tools-umbraco-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `umbraco-site-builder`, `umbraco-tester` | `ai-agents/` |
| The skill `umbraco-scenarios` | `ai-skills/` |
| The command `/umbraco-test` | `ai-commands/` |
| The prompts `umbraco-build-and-test`, `umbraco-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate umbraco --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install umbraco
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the .NET SDK, the site and the script that talks to its Management API are the containers'. The plugin asks for no
command of its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not
offer the other runtimes of the workspace yet.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-umbraco-project.sh` | The builder, in the Build list as **Umbraco (the official templates and starter kit, on SQLite)**, installed into every sites folder |
| `commands/cmd-tools-umbraco-cli.sh` | `dotnet` and the run of a site: what the site is, a dotnet command, a new publish, a restart, its log, what it holds, the default accounts |
| `scripts/functions/fun-umbraco.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_umbraco_users`, `add_umbraco_users`, `cancel_umbraco_users`, `testing_configure_umbraco`) |
| `scripts/args/arg-umbraco.sh`, `arg-umbraco-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/umbraco-site.py` | The step pack's site script: the accounts, the member, the counts and the tidy of a site through its Management API, run in the web container, the password on its standard input |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/umbraco-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/umbraco-tester.md` | The agent that writes and runs scenarios with the Umbraco step pack |
| `ai/skills/umbraco-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/umbraco-test.md` | The slash command `/umbraco-test <site>`: set up, match every step, run, report |
| `ai/prompts/umbraco-build-and-test.md`, `umbraco-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Umbraco here |
| `features/umbraco.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

An Umbraco site is a .NET app with its own server and its own database, and DDEV has no project type for it. The
plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Umbraco |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=generic --docroot=app --omit-containers=db`: the web container runs the published site as a daemon and the router sends ports 80 and 443 of the project's address to its port (5000); no database of the container tool's own |
| Recognised by | The DDEV project type | The file `.ddev/config.umbraco.yaml`: the daemon of the site, its port, its settings, and the plugin's claim on the project |
| The runtime | PHP of the web image | The .NET SDK of the release (11.0 for the 19.x line), copied from its official image into the web image (`.ddev/web-build/Dockerfile.umbraco`); the web container capped at 1.5 GB |
| Getting the code | `wp core download` | `dotnet new install Umbraco.Templates::<release>`, then `dotnet new umbraco` in the web container; NuGet keeps its downloads in the project (`.nuget/`) |
| Install | `wp core install` | `--install`: the official starter kit and the unattended install, its first account read once from a file only the project's user reads, removed after |
| Database | The container tool's | SQLite, in `data/` of the project |
| Running it | PHP-FPM | `dotnet publish -c Release`, then the published site in Production, behind the router's HTTPS (`ASPNETCORE_FORWARDEDHEADERS_ENABLED`) |
| Accounts | WP-CLI | The site's own Management API, by a script in the web container, the password on its standard input |
| Removing it | `ddev delete` | The same, and the project's folder takes the NuGet downloads with it |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`umbraco`) |

No public domain, no hosted service, no paid add-on and no account anywhere: the site answers at
`https://<name>.ddev.site` through the container tool's router.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Umbraco (the build makes them with its own tools).

| User | Role in Umbraco | What they can do |
| --- | --- | --- |
| `administrator` | Administrators | Everything |
| `editor` | Editors | Creates, updates and publishes content |
| `writer` | Writers | Creates and updates content, cannot publish |

Roles as Umbraco documents them: https://docs.umbraco.com/umbraco-cms/fundamentals/data/users/

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-umbraco-project.sh umbracosite --install --add-users                            # the current release, 19.0.0
bash cmd-umbraco-project.sh umbracosite --umbraco-version 19.0.0 --install --add-users  # a release of the 19.x line
bash cmd-umbraco-project.sh umbracobare                                                  # the template as it is
```

| Flag | What it does |
| --- | --- |
| `--install` | The official starter kit (`Umbraco.TheStarterKit` of the site's release: pages, a blog, media, a contact form) and the unattended install on SQLite with the administrator account. Without it the template is built as it is, and the browser shows the installer |
| `--add-users` | With `--install`: the accounts editor and writer, and the member `member@example.com` in the member group Subscribers |
| `--umbraco-version <x.y.z>` | The release of the official templates, and so of the site: a 19.x release, `19.0.0` (the current one) by default. The 17.x long-term-support line is not offered yet: its Management API signs in with tokens, which the accounts step does not do |
| `--launch` | Open the back office when the site is ready |

The site answers at `https://umbracosite.ddev.site`, its back office at `/umbraco`. A project of the same name is
deleted first. The .NET name of the site is the project name in Pascal case (`umbracosite`: `Umbracosite`,
`my-site`: `MySite`).

A build takes about five minutes the first time (the SDK's image is about 900 MB, and NuGet downloads the site's
packages into the project) and two or three after that; the site then uses a little over 1 GB of memory, so the web
container is capped at 1.5 GB. Check the free memory and disk first (`free -g`, `df -h /`), and build one site at a
time on a machine others use.

The templates of 19.0.0 name the starter kit 18.0.0, which cannot go with 19: the builder pins the starter kit to the
site's own release.

### Work on a site

```bash
bash cmd-tools-umbraco-cli.sh umbracosite                            # versions, addresses, accounts
bash cmd-tools-umbraco-cli.sh umbracosite --dotnet "list package"    # a dotnet command in the site folder of the web container
bash cmd-tools-umbraco-cli.sh umbracosite --dotnet="--info"          # options alone: joined to the flag with =
bash cmd-tools-umbraco-cli.sh umbracosite --rebuild                  # publish again after a change to the code, and restart
bash cmd-tools-umbraco-cli.sh umbracosite --restart                  # restart the site and wait for it
bash cmd-tools-umbraco-cli.sh umbracosite --logs                     # the end of the web container's log
bash cmd-tools-umbraco-cli.sh umbracosite --counts                   # what the site holds: documents, media, members, users
bash cmd-tools-umbraco-cli.sh umbracosite --add-users                # the default accounts
bash cmd-tools-umbraco-cli.sh umbracosite --cancel-users             # delete them again
```

`dotnet` runs in the web container with the project's NuGet downloads. A value of `--dotnet` that starts with a
dash (options alone, as `--info`) is joined to the flag with `=`, or the tool takes it for an option of its own. The
site's code is in `app/` of the project: change it, then `--rebuild`.

### The default accounts

| Account | Address | User group | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Administrators (the account of the unattended install) | `administrator` |
| `editor` | `editor@example.com` | Editors: creates, updates and publishes content | `editor` |
| `writer` | `writer@example.com` | Writers: creates and updates content, may not publish it | `writer` |

Each account has the password of the workspace's other default lists and logs in to the back office with its email
address. With them comes the member `member@example.com` in the member group Subscribers (the site's front-end
account). They are made through the site's own Management API, by the site script run in the web container (the
password on its standard input: never on a command line or in a file), which puts an account that is there already
back in its group and state (its password, unlocked, enabled). An account of your own stays when the default
accounts are added or cancelled again; the administrator of the install stays always. They are for local sites and
for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh umbracosite umbraco       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh umbracosite umbraco
```

A site built without `--install` is not installed, and so has no place for the default accounts: the tools say so and
change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh umbracosite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh umbracosite --run            # run the suite in the container
bash cmd-tools-testing.sh umbracosite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For an Umbraco site it also adds `@webship-js/umbraco-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the users registry (the handles above, by their email addresses, overridable with
`CMS_<HANDLE>_EMAIL` and `CMS_<HANDLE>_PASSWORD`), the browser messages the step pack's scenarios turn off, the tags
that keep the pack's assertions that must fail out of a normal run, and the site's address in place of the starter's
`http://localhost:8080`. It places `tests/features/site.feature` when the project has none, and makes sure the default
accounts are in an installed site once it answers again (installing the webship-js add-on restarts the project, and
the site with it). Run it again and it adds what is missing and keeps what you changed.

Until `@webship-js/umbraco-steps` is on npm, give the testing setup its tarball (`npm pack` of the pack) with
`bash cmd-tools-testing.sh umbracosite --add-steps <path to the tarball>`, then run the setup again.

A scenario of your own reads like this one, from the step pack's phrases (the skill `umbraco-scenarios` lists them
by area):

```gherkin
Feature: What a writer may do
  Scenario: A writer saves a draft and may not publish it
    Given I am a logged in user with the "writer" user
    When I create a "Blogpost" item under "Blog" named "Webship writer draft"
    And I set the property "Page Title" to "A draft of a writer"
    And I set the property "Excerpt" to "Waiting for an editor."
    Then I should not be able to "Save and publish" the item
    When I save the item
    Then the status of the item should be "Unpublished"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `umbraco-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `umbraco-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `umbraco-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the starter kit and the default accounts |
| Command | `/umbraco-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `umbraco-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `umbraco-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh umbraco-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh umbraco-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh umbraco-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/umbraco.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
