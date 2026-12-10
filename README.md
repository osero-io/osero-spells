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

The repo ships a [devenv](https://devenv.sh/) environment with Foundry preinstalled:

```shell
devenv shell
```

Alternatively, install [Foundry](https://getfoundry.sh/) yourself.

Fetch the dependencies with:

```shell
scripts/init-submodules.sh
```

It shallowly clones only the submodules the build uses (about 100 MB, under a minute), instead of the ~230 nested
repositories that `git submodule update --init --recursive` fetches.

Tests fork Ethereum mainnet and Base, so archive-capable RPC endpoints are required in `.env`:

```shell
MAINNET_RPC_URL=<your-ethereum-mainnet-archive-rpc-url>
BASE_RPC_URL=<your-base-archive-rpc-url>
```

`BASE_RPC_URL` falls back to the public `https://mainnet.base.org` endpoint when unset.

## Build

```shell
forge build
```

## Test

Spell tests only (what matters for a spell review — the library tests don't count toward spell
coverage):

```shell
forge test --match-path "src/proposals/*"
```

Everything, including library unit tests (CI runs this):

```shell
forge test
```

## Format

```shell
forge fmt
```

CI enforces `forge fmt --check` (in its own job) and `forge build --sizes` plus the full test suite (in a second job,
on the dependencies `scripts/init-submodules.sh` fetches). Pushes to `main` and pull requests trigger it.
