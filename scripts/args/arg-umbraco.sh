#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site: the official starter kit (its pages, blog, media and contact form), and the unattended install on SQLite with the administrator account. Without it the template is built as it is, and the browser shows the installer.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the other default accounts (editor in the Editors group, writer in the Writers group) and the member member@example.com in the member group Subscribers: the ones the test scenarios log in as.')
parser.add_argument('-u', '--umbraco-version',
                    default="",
                    help='The release of the official templates, and so of the site: a 19.x release, 19.0.0 (the current one) by default. The 17.x long-term-support line is not offered yet (its Management API signs in with tokens). Example: --umbraco-version 19.0.0')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the back office in a browser when the site is ready.')
ARGEOF
