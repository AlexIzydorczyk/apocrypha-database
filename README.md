# Apocrypharius

Research database of medieval apocryphal texts and the manuscripts that preserve them:
<https://apocrypharius.com>

## What's in it

- **Apocrypha** (the works) with **titles** in several languages and catalogue numbers.
- **Manuscripts** → **booklets** → **contents** → **texts** → **sections**, plus
  **ownerships** (provenance).
- **Booklists** (medieval library catalogues) and **modern sources** (bibliography, at `/bibliography`).
- Authority lists: people, institutions, locations, religious orders, languages, writing systems.

Most grid pages are readable without logging in; editing needs an `editor` or `admin`
account. Admins create accounts (there is no public sign-up).

## Stack

Ruby on Rails 7.0 (Ruby 3.0.3) and PostgreSQL. Devise for logins, AG Grid for the
spreadsheet-style tables, jQuery / Vue 2 / Bootstrap from CDNs.

Production is one DigitalOcean droplet running nginx + Passenger with PostgreSQL on the
same machine. DNS is managed in DigitalOcean.

## Deploying

Deploys use [Capistrano](https://capistranorb.com) from your own computer. It logs in to
the server over SSH, has the server fetch `main` from GitHub (read-only deploy key),
installs gems, precompiles assets, runs migrations, switches to the new release and
restarts the app. The last 5 releases are kept, so a bad deploy can be rolled back.

One-time setup:

1. Install a current Ruby: `brew install ruby` (macOS).
2. Get SSH access as `deploy` on the server: add your public key to
   `/home/deploy/.ssh/authorized_keys` (the DigitalOcean web console works for this).

Then, after merging your changes into `main` on GitHub:

```sh
bin/deploy check      # optional: confirm the server is ready
bin/deploy            # deploy main
bin/deploy rollback   # go back to the previous release if something broke
```

## Keeping it fast

- Grid rows are kept until the data changes (`app/models/grid_cache.rb`), and a deploy ends by opening the main
  pages once to fill them.
- Everything a page needs before it can show anything is served by this app, not by other websites. The big
  libraries that only some pages use load after the navigation bar (`app/views/layouts/_page_libraries.html.erb`).
- AG Grid Enterprise is commercial, so it isn't in this repository: a deploy puts it in place (`lib/capistrano/tasks/ag_grid.rake`).
- **After using a new icon, run `bin/update-icons`** and commit the result: the icon font holds only the icons in use.
- `config/nginx/speed.conf` has the web server's settings. A deploy doesn't copy it: on a new server, put it in
  `/etc/nginx/conf.d/`.

## Asking questions with Claude

`https://apocrypharius.com/mcp` lets Claude query the database (it is an
[MCP](https://modelcontextprotocol.io) server). It is part of this app, read-only, and needs no
sign-in: everything it can read is content, never accounts, the change log or saved grid views.

- claude.ai and the Claude apps: in the connector settings choose *Add custom connector*, and paste the address.
- Claude Code: `claude mcp add --transport http apocrypharius https://apocrypharius.com/mcp`

Where things are:

- `config/mcp_guide.md` is what Claude reads before its first query: how the tables connect, which
  fields mislead, and SQL for the common joins. **If Claude keeps misreading something, fix it there.**
  Tables and columns are listed from the live database, so they don't need to be added.
- `app/controllers/mcp_controller.rb` defines the three tools; `app/models/research_database.rb` runs
  the queries and sets the limits (time, rows, characters).
- `bin/setup-mcp-reader` makes the database login the queries run as. Run it again after adding a
  table that Claude should read. A new table with private data must first go in its `PRIVATE_TABLES`.

### The query log

Every query is kept in the table `mcp_requests`: the SQL, the question behind it in Claude's words, how long it
took, how many rows came back, any error, and which program and IP address it came from. `app/models/mcp_request.rb`
explains each column. The newest 50,000 are kept, for at most a year. Claude itself can't read this table.

For Claude Code the IP address is the person's own. For claude.ai and the Claude apps it is Anthropic's, and
nothing they send says who the person is.

To look at it, run this on the server as `deploy`:

```sh
psql apocrypha-database -c "SELECT created_at, client_name, ip_address, question, rows_total, duration_ms, error FROM mcp_requests WHERE action = 'run_query' ORDER BY id DESC LIMIT 30"
```

Use `ORDER BY duration_ms DESC` for the slowest, or add `AND error IS NOT NULL` for the ones that failed. Add
`query` to the columns to see the SQL.

### Switching it off, and setting up a new server

To switch it off at once, run this on the server as `deploy`; `ALTER ROLE mcp_reader LOGIN` switches it back on:

```sh
psql apocrypha-database -c 'ALTER ROLE mcp_reader NOLOGIN'
```

On a new server, also run the following as root. A query can ask for a value of up to 1 GB; this makes such a
query fail by itself, instead of using up the server's memory:

```sh
mkdir -p /etc/systemd/system/postgresql@16-main.service.d
printf '[Service]\nLimitAS=700M\n' > /etc/systemd/system/postgresql@16-main.service.d/memory.conf
systemctl daemon-reload && systemctl restart postgresql@16-main
sudo -u postgres psql -c "ALTER ROLE mcp_reader SET temp_file_limit = '500MB'"
```

## Secrets

`config/master.key` is not in git. It decrypts `config/credentials.yml.enc`, which holds
the email password and `secret_key_base`. Keep a copy in a password manager; the server
has its own copy in the shared config directory.

## Backups

- Nightly: a database dump is uploaded to DigitalOcean Spaces (last 5 kept).
- Weekly: DigitalOcean backups of the whole droplet.

## Known issues

- Outgoing email is blocked on the droplet, so password resets and the contact form
  don't send. Fix with an email-sending service on port 2525, or by having
  DigitalOcean lift the block.
- There are no automated tests.
