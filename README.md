# relate in GitHub Actions

A working example of running a graph database in CI without Docker: install
[relate](https://relatedb.ai), seed it, query it, and tear it down.

Everything here runs on a stock `ubuntu-latest` runner. There is no container,
no image pull and no service definition. `relate` is a single binary that
installs in a couple of seconds.

See [`.github/workflows/relate.yml`](.github/workflows/relate.yml) for the whole
thing. It has two jobs, because there are two ways you are likely to want this.

## Job 1: seed and query with the CLI

The smallest useful thing. `relate query` opens the store directly, so there is
no server and no client library involved:

```bash
relate query --database ./db < seed.cypher
relate query --database ./db --mode table < query.cypher
```

The workflow then asserts on the result rather than just printing it, so the
job fails if the data is wrong:

```bash
relate query --database ./db --json "MATCH ... RETURN p.name AS person" > result.json
jq -e '[.data[].person] == ["Ada","Grace"]' result.json
```

Note the shape: `--json` returns `{"data": [...], "timings": {...}}`, so the
rows are under `.data`.

## Job 2: integration tests over Bolt

This is the shape you want if you are replacing Testcontainers. `relate serve`
exposes the Neo4j HTTP Query API v2 and Bolt, so a real `neo4j-driver` connects
to it with no changes — [`graph.test.js`](graph.test.js) does not know it is
talking to relate:

```js
const driver = neo4j.driver(
  `bolt://127.0.0.1:${BOLT_PORT}`,
  neo4j.auth.basic(USER, PASSWORD),
);
```

[`scripts/start-relate.sh`](scripts/start-relate.sh) starts the server, records
its PID, and polls the `GET /` discovery document until it answers. It also
checks on every pass that the process is still alive, so a port clash reports
the real error immediately instead of waiting out the timeout:

```
relate serve exited during startup:
Error: serve --bolt 7687: cannot bind 127.0.0.1:7687: Address already in use
```

[`scripts/stop-relate.sh`](scripts/stop-relate.sh) stops it, and the workflow
calls it under `if: always()` so a failing test still tears the server down.

## Run it locally

```bash
curl -sSfL https://relatedb.ai/install.sh | bash
npm install

relate query --database ./db < seed.cypher
./scripts/start-relate.sh
npm test
./scripts/stop-relate.sh
rm -rf ./db
```

Override the ports if 7474 or 7687 are taken:

```bash
HTTP_PORT=7477 BOLT_PORT=7689 ./scripts/start-relate.sh
BOLT_PORT=7689 npm test
```

## Copying this into your own repo

You need four things: the install step, a seed, a way to start and stop the
server, and teardown under `if: always()`.

```yaml
- name: Install relate
  run: |
    curl -sSfL https://relatedb.ai/install.sh | bash
    echo "$HOME/.local/bin" >> "$GITHUB_PATH"
```

`$GITHUB_PATH` only affects *later* steps, so if you want to verify the install
in the same step, call the binary by its full path:
`"$HOME/.local/bin/relate" --version`.

In a test suite it is usually better to let the OS pick free ports than to
hard-code 7474 and 7687 — two suites running at once will collide otherwise.

## What this does not give you

relate is one engine speaking Cypher 25. If your suite runs a matrix across
Neo4j 4.4, 5 and 2025 to catch version-specific behaviour, relate cannot stand
in for that, and a matrix that runs five times against one engine reports
coverage it does not have. Keep a Docker job for the matrix and run relate for
everything else.

`relate serve` has no TLS. Bind it to `127.0.0.1` (the default) and keep it
there.
