Build an Umbraco site with the official starter kit and its default accounts in a sites folder and prove it with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the Umbraco site named <name> at the release <19.0.0|17.9.0> with its default accounts in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · its back office at https://<name>.ddev.site/umbraco · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a site somebody still needs
# the .NET SDK image is about 900 MB the first time, the web container takes up to 1.5 GB: check free -g and df -h / first, build one site at a time
# nothing on the host: no dotnet outside the containers; no public domain, no paid add-on, no account anywhere
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-umbraco-project.sh <name> --umbraco-version <19.0.0|17.9.0> --install --add-users
   (the SDK's image, the site made with dotnet new umbraco and its starter kit, the unattended install, the accounts through the Management API)
2. bash cmd-tools-umbraco-cli.sh <name>
   tell me the versions, the addresses and the accounts it lists
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the users registry and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the versions, how many scenarios and steps passed.
Then ask me whether to keep the site or remove it with: bash cmd-tools-remove.sh <name>
"""
```
