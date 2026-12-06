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
