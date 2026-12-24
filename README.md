# Todo

A small to-do list in Phoenix LiveView, styled with
[Armature](https://hex.pm/packages/armature). It is a starting point for a new
application: one page, one table, and the checks already set up.

You can add an item, tick or untick it, delete it, and show all, active or done
items. The list is stored in PostgreSQL. There are no accounts, so everyone who
opens the page sees the same list.

## Prerequisites

- Elixir 1.17 or later. It was built and tested on Elixir 1.20 with Erlang/OTP 29.
- PostgreSQL on localhost, with the user `postgres` and the password
  `postgres`. To use others, change `config/dev.exs` and `config/test.exs`.

Node.js is not needed.

## Run it

```sh
mix setup        # dependencies, database and assets
mix phx.server
```

Open <http://localhost:4000>. To use another port, run
`PORT=4001 mix phx.server`.

## Check it

`mix test` runs the tests. `.hone-gates.json` lists every check that must pass
before a push. To run them all, with [jq](https://jqlang.org) installed:

```sh
jq -r '.gates[].command' .hone-gates.json | sh -e
```

The first Dialyzer run is slow, because it analyses the dependencies.

## Host it on Roost

Push a version tag, such as `v0.2.0`, to publish a version. The workflow
(`.github/workflows/release.yml`) runs the tests, builds the application and
publishes a GitHub Release with the built application and its `roost.json`.
[Roost](https://roosthosting.ca) then offers it under **Versions**. The workflow
deploys nothing. You choose the version in Roost, which supplies the database and
the settings.

`mix phx.gen.release --docker` made the `Dockerfile`, `lib/todo/release.ex` and
`rel/`. Roost does not use the `Dockerfile`.

## Where things are

| Path | What it holds |
| --- | --- |
| `lib/todo/items.ex` | Reading and changing items |
| `lib/todo/items/item.ex` | The item and its validation |
| `lib/todo_web/live/items_live.ex` | The page |
| `assets/css/tokens.css` | The app's colours and type sizes |
| `assets/css/app.css` | The page's arrangement |
