# Osero Spells

Spells (governance payloads) for the Osero Prime Agent in the Sky ecosystem.

Spells live in `src/proposals/`, one `OseroEthereum_YYYYMMDD.sol` payload plus its
`OseroEthereum_YYYYMMDD.t.sol` fork tests per target date. Payloads are executed by the Osero
SubProxy through the [StarGuard](https://github.com/sky-ecosystem/star-guard): governance plots the
payload address and codehash, then anyone can `exec()` it. Shared, always-run tests and helpers live
in `src/test-harness/`.

## Cross-chain spells (Base)

Following [spark-spells](https://github.com/sparkdotfi/spark-spells) and
[grove-spells](https://github.com/grove-labs/grove-spells), a spell with actions on Base has two
payloads for the same date:

- `OseroEthereum_YYYYMMDD.sol` inherits `OseroPayloadEthereum`. It runs the Ethereum actions in
  `_execute()`, then, when `PAYLOAD_BASE` is set in its constructor, relays an `Executor.queue` message
  for the Base payload through the Base `L1CrossDomainMessenger` to the Osero Receiver on Base.
- `OseroBase_YYYYMMDD.sol` inherits `OseroPayloadBase`. Once the message arrives, anyone can
  `execute` the queued actions set on the Osero Executor on Base, which delegatecalls the payload.

All tests, including the Base ones, stay in the Ethereum test file, which extends
`CommonBaseSpellTests` (`src/test-harness/CrossChainSpellRunner.sol` forks both chains, executes the
Ethereum spell, relays the message and executes the actions set on Base).

Deployment order: deploy the Base payload on Base, set its address as `PAYLOAD_BASE` in an Ethereum
spell constructor (`constructor() { PAYLOAD_BASE = 0x...; }`) and as `DEPLOYED_BASE_PAYLOAD` in the
tests, then deploy the Ethereum spell and set `DEPLOYED_PAYLOAD`. Until then, the tests run the Ethereum
spell with `PAYLOAD_BASE` set to a freshly deployed Base payload, through the test-only
`OseroEthereum_YYYYMMDD_WithBasePayload` subclass in the test file. It only adds that constructor, and
`test_ETHEREUM_payloadWithBasePayloadMatchesSpellBytecode` checks it has the spell's runtime code, so every
test runs the spell's own relay.

## Setup

The repo pins its tools in `mise.toml`: [Foundry](https://getfoundry.sh/) and [varlock](https://varlock.dev), which
loads the env. Install [mise](https://mise.jdx.dev/), then the tools:

```shell
mise install
```

`mise tasks` lists every task. Fetch the dependencies with:

```shell
mise run init
```

It runs `scripts/init-submodules.sh`, which shallowly clones only the submodules the build uses (about 100 MB, under a
minute), instead of the ~230 nested repositories that `git submodule update --init --recursive` fetches.

Tests fork Ethereum mainnet and Base, so they need archive-capable RPC endpoints. `.env.schema` declares the variables;
set their values in the git-ignored `.env.local` (Forge reads `.env` itself on every command, so values there also reach
tasks that skip varlock):

```shell
MAINNET_RPC_URL=<your-ethereum-mainnet-archive-rpc-url>
BASE_RPC_URL=<your-base-archive-rpc-url>
```

`BASE_RPC_URL` defaults to the public `https://mainnet.base.org` endpoint. Check the env with `mise run env`, which
validates it against the schema and masks the values.

The tasks that need the env (`test`, `test:spells` and `script`) run their command under `varlock run`, which loads and
validates it first. The other tasks skip varlock. Extra arguments go to the wrapped command, for example
`mise run test -- --match-test test_ETHEREUM -vvv`.

## Build

```shell
mise run build
```

## Test

Active spell tests in `src/proposals/` only (what matters for a spell review — the library tests don't count toward spell
coverage):

```shell
mise run test:spells
```

Everything, including library unit tests:

```shell
mise run test
```

## Scripts

`mise run script -- <script path> [forge script flags]` runs `forge script` with the env loaded.

## Format

```shell
mise run fmt
```

## CI

CI installs the tools through `mise.toml` and runs the same tasks: `mise run fmt:check` in its own job, and
`mise run build -- --sizes` plus `mise run test` in a second job, on the dependencies `mise run init` fetches. Pushes
to `main` and pull requests trigger it. `mise run ci` runs those checks locally, in that order.
