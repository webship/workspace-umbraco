#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Umbraco project in this workspace.')
parser.add_argument('-n', '--dotnet',
                    default="_none_",
                    help='A dotnet command and its options, run in the site folder of the web container. A value that starts with a dash is joined to the flag with =. Example: --dotnet "list package", --dotnet "build" or --dotnet="--info"')
parser.add_argument('-r', '--rebuild',
                    action='store_true',
                    default=False,
                    help='Publish the site again (after a change to its code) and restart it.')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the site, and wait for it.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the log of the site\'s web container.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (documents, the recycle bins, media, document types, members, member groups, users, user groups), through its Management API.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (editor, writer) and the member through the site\'s Management API. An account that is there already gets its password, its group and its state back.')
parser.add_argument('-c', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Delete the default accounts editor and writer and the member through the site\'s Management API (the administrator of the install stays).')
ARGEOF
