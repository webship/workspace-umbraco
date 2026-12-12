Feature: The site answers, its back office lets its accounts in, and a page goes live
  As the owner of the site
  I want the login, each default account and publishing to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-umbraco-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the official starter kit).

  @critical
  Scenario: The home page answers, with its main navigation
    Given I am not logged in
    When I go to the homepage
    Then the main navigation should offer "Blog"
    And the path "/no-such-page/" should show the page not found page

  Scenario: An editor logs in through the form and out again
    Given I am not logged in
    When I log in with the "editor" user
    Then I should be logged in to the back office as "editor"
    When I log out of the back office
    Then I should not be logged in to the back office

  Scenario Outline: The <account> account logs in
    Given I am a logged in user with the "<account>" user
    Then I should be logged in to the back office as "<account>"

    Examples:
      | account       |
      | administrator |
      | editor        |
      | writer        |

  # The refused login answers 401, which the browser logs as an error of the page.
  @js-off
  Scenario: An unknown account is refused
    Given I am not logged in
    When I log in to the back office as "nobody@example.com" with the password "not-the-right-one"
    Then the back office should refuse the login with "Oops! We couldn't log you in."

  Scenario: An editor publishes a post, and the site shows it
    Given I am a logged in user with the "editor" user
    When I create a "Blogpost" item under "Blog" named "Webship first post"
    And I set the property "Page Title" to "A post written by a test"
    And I set the property "Excerpt" to "The first lines of the post."
    And I save and publish the item
    Then the back office should notify "Document published"
    And the path "/blog/webship-first-post/" should show "A post written by a test"
