# VinuChain Name Service (currently on testnet)

VinuChain Name Service (VNS) is the VinuChain name service, currently deployed
on testnet (chain 206). It provides ENS-compatible `.vinu` name resolution: wallets
and explorer clients can resolve names such as `example.vinu` to VinuChain
addresses, and addresses can set a primary reverse name.

VNS is built on the `@ensdomains/ens-contracts` v1.7.0 stack, ported to `.vinu`.
It is not deployed on mainnet (chain 207); mainnet VNS addresses do not exist.

VNS is deployed as ordinary EVM contracts. It does not require a VinuChain node
upgrade, genesis change, or consensus rule change.

## Testnet deployment

These are the active VNS contracts as of the 2026-05-18 oracle-stack switch. The
registrar controller, premium price oracle, and bulk renewal helper were
redeployed on that date against the real `VinuUsdOracle`; the previous-stack
addresses are listed under "Legacy contracts" below for provenance only.

| Contract | Address |
| --- | --- |
| VNS Registry | `0x75a267fe2910BF96bA42924a67411E1091Be97C3` |
| Root | `0xeC612586627a4315954fA80ba3982D28c15735bE` |
| Reverse Registrar | `0xB7d2D6C6c897cEfe6D4a92164DCBdAA9a6294FD7` |
| Default Reverse Registrar | `0x787e8D94D39a2c296E8Aeca482a522BCDA5d2F2E` |
| Default Reverse Resolver | `0x22Df7D962e56619145ec448a0F7cEB6A7C844cD2` |
| VNS Base Registrar | `0x9e450D84E12090c7A927ec369D514c969F76f11C` |
| Owned Resolver | `0xF45Ee4Be3C1f93B6daD46d3d4A5264151C084794` |
| Static Metadata Service | `0xAE8B12256B7AFEdc250914501867cbaC0a5A9eeB` |
| Name Wrapper | `0x7e82c20DB1E128F73D0370Ea05CA98d0CCDB5E26` |
| VinuUsdOracle | `0x9cBc3aFC0a2429b55355bb0902D8b51348f715B5` |
| Exponential Premium Price Oracle | `0x5fbF391bA9Cb5E856137a1A287CCFF4828FfB921` |
| VNS Registrar Controller (pausable) | `0x3Ab5bfC6486395Ee144b8014da6590DF5b760aC6` |
| VNS Bulk Renewal | `0xD67cB7047542E0EC3ea8c33463E13894e7e82670` |
| VNS Public Resolver | `0x4A48039E378d7a29A27BC737d9D6E303D46A6620` |
| Gateway Provider | `0xbd3D532604cDC469aF0C69e7D8fbC11420eB7BaC` |
| Universal Resolver | `0x79165046bac745Aad2649b2278EEb1389AA577AA` |

### Legacy contracts (revoked 2026-05-18, retained for provenance only)

These addresses were active before the 2026-05-18 oracle-stack switch. Their
controller permissions on the base registrar, name wrapper, reverse registrar,
and default reverse registrar were revoked at blocks 1462432–1462435. Do not
send transactions to these contracts — they no longer have registrar or
wrapper permissions and quotes from the legacy oracle are divorced from the
live VC/USD rate.

| Contract | Address |
| --- | --- |
| Legacy Dummy Oracle | `0xa99e68A0E3e78d16252f6C6460b8c8F8D613a0B9` |
| Legacy Exponential Premium Price Oracle | `0x8B889e24679BfB83af796dAD6676C85237ca3b31` |
| Legacy VNS Registrar Controller | `0x24Cf3e3094787c223ee2Ba6b106DC15d4474a844` |
| Legacy VNS Bulk Renewal | `0xb666eDA6Fb0180741923Ef2ff8f35AfE5642eB76` |
| Previous VinuUsdOracle | `0x02387e01050340d51d328Bb8cC088f9488C2c5Ff` |
| Previous Exponential Premium Price Oracle | `0x46f987cb963122BdF172Af1CA81AC7dF0616d11F` |
| Previous VNS Registrar Controller | `0xe793903D6C81ED9E907f3B8EaD820deBEDf63C21` |
| Previous VNS Bulk Renewal | `0x810e4C552Db16c83009a03F135A646BeBeEcc20b` |
| Retired VNS Registrar Controller (replaced 2026-05-21 by the pausable controller; pending commits there must be re-committed on the new address) | `0x313b4C7CDe49a74983205c938f904b4a488bDb14` |
| Retired VinuUsdOracle (replaced FILL-DATE) | `0xde7931dCA452Be9647e4AF13C92edCFac1f26d52` |
| Retired Exponential Premium Price Oracle (replaced FILL-DATE) | `0xf165a2a7858C6E215e56B27a3Bf4565Bcf16e226` |
| Retired VNS Registrar Controller (replaced FILL-DATE; pending commits there must be re-committed on the new address) | `0x67f98dD44B88bE9fAB06e3b94C77EB2444E81695` |
| Retired VNS Bulk Renewal (replaced FILL-DATE) | `0xAF71860B1f2a7702b25A1d9E6C1E2cE4008aFf5C` |

Network details:

* Chain ID: `206`
* RPC: `https://testnet-rpc.vinuchain.org`
* Top-level domain: `.vinu`
* `.vinu` namehash:
  `0x8b2c096e21786c9afa7a1fedd1b69a27848cce61a49ec6363cd582b31efa6694`
* `.vinu` labelhash:
  `0xf51f7b42cfc94df97ddae258deab475433ad9c881402cfc605a5e6b28b861605`

The deployment provenance, patched source snapshots, and ABIs are tracked in
the `vinuchain-lists` repository under `contracts/vns/`.

## Contract baseline

VNS is based on the official `@ensdomains/ens-contracts` package version
`1.7.0`, with the ENS `.eth` registrar and wrapper constants patched to `.vinu`.
The VNS deployment keeps the registry, base registrar, commit/reveal registrar
controller, public resolver, reverse registrar, name wrapper, bulk renewal, and
universal resolver surface.

The DNSSEC registrar, DNS oracle flow, offchain DNS integration, P-256
verification path, L2 reverse registrar, and migration contracts are not part of
the current VNS testnet deployment. Those components are not needed for native
`.vinu` registration and address resolution, and the DNSSEC path depends on
Ethereum precompile assumptions that VinuChain does not currently expose.

## Explorer support

The testnet explorer is configured to expose VNS through the Blockscout-style
name-service API and to use it in search results.

Supported explorer behavior:

* Search `name.vinu` and open the resolved address.
* Show a primary `ens_domain_name` value on address API responses when reverse
  resolution is set.
* Batch-resolve address names for address, transaction, token transfer,
  internal transaction, log, withdrawal, and search API responses.
* Query VNS protocol metadata at `/api/v1/206/protocols`.

The explorer integration is intentionally read-through for the initial testnet
deployment. It resolves exact names and reverse names from the live VNS
contracts instead of running a separate full historical name index.

## Smoke check

The initial testnet smoke name is `codexvns.vinu`.

Expected resolution:

* `codexvns.vinu` resolves to
  `0xf9c82B1117e8BeA97843042521B8FBC93044f347`
* The same address resolves back to `codexvns.vinu`

## Pricing oracle

VNS pricing on testnet is a three-layer stack that converts a USD-denominated
rent curve into the VC amount enforced at registration and renewal time.

1. `VinuUsdOracle` at `0x9cBc3aFC0a2429b55355bb0902D8b51348f715B5` is an
   owner-updated VC/USD feed. It stores the answer with 8 decimals and
   enforces a configured staleness window, absolute answer bounds, and a
   per-update relative-change cap. If any of those guards fail the feed
   reverts on read, which causes price reads, registrations, and renewals to
   fail until a fresh answer is accepted. `commit(bytes32)` only stores the
   commitment and does not read pricing.
2. Exponential Premium Price Oracle at
   `0x5fbF391bA9Cb5E856137a1A287CCFF4828FfB921` holds the owner-governed USD
   rent curve for 1-, 2-, 3-, 4-, and 5+ character names and converts that
   curve into VC at quote time using the live `VinuUsdOracle` answer.
3. VNS Registrar Controller at `0x3Ab5bfC6486395Ee144b8014da6590DF5b760aC6`
   stores commitments in `commit(bytes32)`, computes pricing inside
   `register` and `renew`, and rejects underpayment against the current
   `rentPrice(...)`. The controller has owner-gated `pause()`/`unpause()`;
   while paused, `commit`/`register`/`renew` revert with `EnforcedPause`.

Active oracle parameters (from the FILL-DATE testnet redeploy):

| Parameter | Value |
| --- | --- |
| Decimals | `8` |
| Max age | `43200` seconds (12 hours) |
| Min accepted answer | `1000` (1e-5 USD per VC) |
| Max accepted answer | `1000000` (1e-2 USD per VC) |
| Max per-update change | `2000` basis points (20%) |
| Min commitment age | `60` seconds |
| Max commitment age | `86400` seconds |
| Source feed | CoinGecko; the VinuSwap V3 pools are advisory |

The feed is refreshed by a scheduled workflow in `vinuchain-lists` that prices VC
from CoinGecko, compares it with the VinuSwap V3 pools, and submits
`VinuUsdOracle.setLatestAnswer(...)`. The pools are advisory: they are too thin
to overrule CoinGecko. If CoinGecko is unavailable, a scheduled run uses the
pool price, but only for a move of at most 20 %.

If CoinGecko's price is more than 20 % away, each scheduled run moves the stored
price one step of at most 20 % towards it, so catching up can take several runs.
Scheduled updates may at most double or halve the price in 24 hours; past that
they stop until a person sends an update by hand or the price comes back within
the limit. The updater enforces this limit, not the contract, and an update sent
by hand restarts it.

The workflow is scheduled every hour at 17 minutes past the hour. GitHub skips
many scheduled runs, so updates are often several hours apart.

### Key management

VNS administration is split across per-role owner keys (role split executed
2026-05-21; owners verifiable on-chain via `owner()`):

* **VNS namespace admin** — `0x9214C638e240eda8D47AAc4A01C57b08C10fcdCd` —
  owns `Root`, Base Registrar, Name Wrapper, Owned Resolver, Gateway
  Provider, the Exponential Premium Price Oracle, the VNS Registrar
  Controller, and the reverse registrars.
* **VNS oracle updater** — `0xD77b037c1F6F8Eb0D21629C97F6E330a7816557e` —
  owns `VinuUsdOracle`. The
  scheduled oracle-update workflow uses this key, so the hourly cron never
  touches namespace or chain-governance surfaces.
* Chain governance (NodeDriverAuth, QuotaContract V2) remains with a
  separate Foundation EOA that holds no VNS roles.

Operationally this means:

* `VinuUsdOracle.setLatestAnswer`, `setMaxAge`, `setBounds`, and
  `setMaxChangeBps` are guarded by `onlyOwner` against the oracle-updater
  EOA. If the oracle key is compromised an attacker can move the VC/USD
  answer inside the configured bounds and max-change cap — but cannot touch
  the namespace or registrar surfaces.
* If the oracle key is lost the feed will freeze. Registrations and renewals
  will keep clearing at the last accepted price for up to 12 hours and then
  start reverting in `latestAnswer()` once the staleness window elapses.
* `Root` ownership lets the holder reassign top-level VNS subnodes such as
  `.vinu` and `addr.reverse`. Loss or compromise of the namespace-admin key
  has the largest blast radius of any VNS administrator on testnet.
* The registrar controller has an owner-gated on-chain `pause()` for
  emergencies (halts `commit`/`register`/`renew`), but there is no
  multi-signature wallet and no time-locked owner rotation on any of the
  VNS administrator surfaces.

## Security status

VNS reuses the audited `@ensdomains/ens-contracts` `1.7.0` codebase. The
patches applied for VNS are recorded in `vns-port.patch` in
`vinuchain-lists/contracts/vns/` and are constant-substitution-only: the
`.eth` namehash, the `.eth` labelhash, the `.vinu` namehash, the `.vinu`
labelhash, and the DNS wire-name helpers in `ETHRegistrarController.sol`,
`NameWrapper.sol`, and `NameCoder.sol`. No control-flow or storage-layout
changes are included in the patch. `VinuUsdOracle` is a VinuChain-specific
owner-controlled price feed.

Security contact: `hello@vinuchain.org`.

## Explorer integration

See [Explorer support](#explorer-support) above for the user-visible
behaviour and search semantics. This section documents the backend
wiring that powers those surfaces.

VinuExplorer surfaces VNS without a separate Blockscout BENS Rust service.
The upstream BENS service does not have a record for VinuChain (chains 206
or 207); both `bens.services.blockscout.com` and its dev variant return
`Network with id <id> not found`. To bridge this, the `vinuexplorer-backend`
fork carries a custom adapter that emits BENS-protocol-shaped envelopes
from local data.

| BENS resource | Where it comes from |
|---------------|---------------------|
| `domain_info` / `/api/v1/206/domains/:name` | `VNSMetadata.domain_info/2` composes from `@known_allocations_by_name`, controller `NameRegistered` log scan, and `address_names` rows with `metadata->>'protocol' = 'VNS'` |
| `address_domain` / `/api/v1/206/addresses/:address` | Reverse-resolution via `VNSMetadata.name_for_address_hash/2` (indexed ERC-721 owner + `address_names` row) |
| `domains:lookup` / `/api/v1/206/domains:lookup` | Bulk enumeration of every registered name — unions controller `NameRegistered` logs with `@known_allocations_by_name`. Supports `name=` substring (auto-strips `.vinu`), `only_active=`, `page_size=`, `page_token=` |
| `addresses:lookup` / `/api/v1/206/addresses:lookup` | Filters bulk enumeration by owner address. Refuses malformed addresses without raising |
| `protocols` / `/api/v1/206/protocols` | Hardcoded `[vns]` protocol entry — the frontend protocol-selector keys off the `id` |
| `domain_events` / `/api/v1/206/domains/:name/events` | Returns `{"items":[]}` (no separate event index yet; a future Graph Node deployment would populate it) |

### Frontend wiring

`NEXT_PUBLIC_NAME_SERVICE_API_HOST` points at the explorer's own host
(`https://testnet.vinuexplorer.org`) rather than at a separate BENS service.
The Next.js page is `/name-services` (the nav label is "VinuChain Name
Service (VNS)"); the per-domain detail page is `/name-services/domains/[name]`.

Every consumer surface gates off `config.features.nameServices`, which becomes
truthy whenever `NEXT_PUBLIC_NAME_SERVICE_API_HOST` is set. The P0 surfaces
wired through that flag are:

* `/name-services` — Domains tab + Clusters tab
* `/name-services/domains/[name]` — detail page
* top-nav button (sidebar / horizontal nav)
* universal search bar (accepts `1.vinu` style queries)
* `/search-results` (search row with `EnsEntity`)
* `/address/[hash]` header — primary VNS badge via `bens:address_domain`
* `/address/[hash]` "Names" tab — `AddressEnsDomains` via `bens:addresses_lookup`
* connected-wallet badge in the user profile widget
* tx-interpretation chips

All address-bearing display surfaces share a single `EnsEntity` component
that URL-encodes the link target (so `/`, `?`, `#`, and `..` in a name
cannot escape the path segment) and safe-displays the name via
`lib/vns/displayName.ts` (strips bidi/zero-width characters, Punycode-encodes
non-ASCII labels, warns on mixed-script labels).

### Mainnet status

VNS is not deployed on mainnet (chain 207). The explorer's `VNSMetadata`
module fails closed on chain 207 — no domain lookups, no reverse resolution,
no metadata emission.

## Oracle refresh runbook

`VinuUsdOracle.latestAnswer()` reverts with `StaleAnswer(updatedAt, maxAge)` if
`block.timestamp - updatedAt > maxAge`. Every downstream price read in
`rentPrice`, `register`, and `renew` propagates that revert. Refresh procedure:

### Cron-driven refresh (normal path)

A scheduled workflow in `vinuchain-lists`, "Update VNS VC/USD Oracle"
(`vns-oracle-update.yml`), runs every hour at `:17` past the hour, using the
`vns-oracle-prod` environment. GitHub skips many scheduled runs, so updates are
often several hours apart, and a missing run is not a failure by itself.

A run of `failure` repeated across multiple ticks means the cron has stopped
refreshing the oracle. The first failed update opens an issue in
`vinuchain-lists`, assigned to the account in the `VNS_ORACLE_ALERT_ASSIGNEE`
repository variable. If that is empty or can't be assigned, the issue opens with
no assignee and only the run summary says so. The next successful workflow
update closes it; a local run doesn't.

Don't count failures to see how much time is left: read `updatedAt()` and
`maxAge()` from the oracle. Its price expires at `updatedAt + maxAge`.

Common failure modes and their fixes:

| Failure error | Cause | Fix |
|---|---|---|
| Oracle key secret missing from `vns-oracle-prod` env | Secret not set | Set the oracle-updater EOA key (owner `0xD77b…557e`) as the environment secret in the `vns-oracle-prod` GitHub Environment |
| `CoinGecko/V3 TWAP deviation … bps exceeds N` | Only in a run by hand without `allow_single_source`, and only if the pools report a real time-weighted price, which they don't today. Scheduled runs log the difference and use CoinGecko | Check the price, then run again with `allow_single_source: true`, or wait for the next scheduled run |
| `Answer update deviation … and the price is from …, not CoinGecko` | The price is more than 20 % away, CoinGecko gave no usable price, and the pool price alone is cheap to move | Wait: scheduled runs continue when CoinGecko is back. Until then the price can expire at `updatedAt + maxAge`, and registrations and renewals stop. If only GitHub's runners can't reach CoinGecko, check the price and use a local run with `VNS_ORACLE_STEP_RECOVERY=1` |
| `Answer update deviation … bps exceeds N` | The price is more than `maxChangeBps` (20 %) away, and the run was started by hand without `step_recovery`. Scheduled testnet runs take one step of at most 20 % each, by themselves | Wait for the scheduled runs. To catch up at once, check the price, then run the workflow by hand with `mode: send` and `step_recovery: true`, which moves the answer in up to five updates of at most 20 % each. If five aren't enough, it sends nothing and says `requires more than 5 step(s)`. That needs a local run with `VNS_ORACLE_STEP_RECOVERY=1` and `VNS_ORACLE_MAX_RECOVERY_STEPS` raised (at most 10) |
| `Answer … is more than 2x away from another answer of the last 24 hours` | Scheduled testnet updates may at most double or halve the price in 24 hours. The run stops here so that a person checks the price | Compare the VC price with other sources. If it is right, run the workflow by hand with `mode: send` and `step_recovery: true`; the limit starts again from that update. If that run says the V3 TWAP guard failed, also tick `allow_single_source`. More than five steps need a local run, as above. If it is wrong, send nothing. Names keep selling at the last stored price, which earlier steps may already have moved, until it expires at `updatedAt + maxAge`; then registrations and renewals stop. Scheduled runs continue by themselves once the price is back within the limit. Waiting alone doesn't lift it |
| `Unable to price VC from CoinGecko or guarded V3 TWAP pools` | Both price sources unreachable | Wait for one of them to recover. The next scheduled run tries again. |
| Workflow stuck in `waiting` | Environment has required reviewers; nobody approved | An admin opens the Actions tab and approves the pending run. |

### Manual refresh (emergency path)

When the cron is broken and the oracle is approaching staleness, refresh from
a local checkout of `vinuchain-lists` with the oracle-owner key in your shell:

```bash
# 1. Read the oracle-owner key into this shell: paste it and press Enter.
#    It isn't shown or saved to a file.
cd ~/vinuchain-lists
read -rs VNS_ORACLE_PRIVATE_KEY && export VNS_ORACLE_PRIVATE_KEY

# 2. Dry-run to confirm reachability and acceptable deviation
VNS_USD_ORACLE_ADDRESS='0x9cBc3aFC0a2429b55355bb0902D8b51348f715B5' \
VNS_ORACLE_CHAIN_ID='206' \
VNS_PRICE_CHAIN_ID='207' \
VNS_ORACLE_REQUIRE_POOL_GUARD='1' \
VNS_ORACLE_RPC_URL='https://testnet-rpc.vinuchain.org' \
VNS_PRICE_RPC_URL='https://rpc.vinuchain.org' \
VNS_ORACLE_MAX_DEVIATION_BPS='750' \
npm run vns:oracle:dry-run

# 3. Broadcast (same env vars + the script's send flag)
VNS_USD_ORACLE_ADDRESS='0x9cBc3aFC0a2429b55355bb0902D8b51348f715B5' \
VNS_ORACLE_CHAIN_ID='206' \
VNS_PRICE_CHAIN_ID='207' \
VNS_ORACLE_REQUIRE_POOL_GUARD='1' \
VNS_ORACLE_RPC_URL='https://testnet-rpc.vinuchain.org' \
VNS_PRICE_RPC_URL='https://rpc.vinuchain.org' \
VNS_ORACLE_MAX_DEVIATION_BPS='750' \
npm run vns:oracle:update

# 4. Verify post-refresh: latestAnswer should not revert
curl -sS https://testnet-rpc.vinuchain.org -X POST -H 'Content-Type: application/json' \
  --data '{"jsonrpc":"2.0","method":"eth_call",
           "params":[{"to":"0x9cBc3aFC0a2429b55355bb0902D8b51348f715B5","data":"0x50d25bcd"},
                     "latest"],"id":1}'
# expected: result is non-revert; decoded uint = vcUsd * 1e8

# 5. Remove the key from the shell
unset VNS_ORACLE_PRIVATE_KEY
```

If the table above calls for a local run, add what you need to steps 2 and 3:

* `VNS_ORACLE_STEP_RECOVERY='1'` if the price is more than 20 % away.
* `VNS_ORACLE_MAX_RECOVERY_STEPS='10'` if five steps aren't enough.
* `VNS_ORACLE_ALLOW_SINGLE_SOURCE='1'` only if the run says the V3 TWAP guard
  failed.

The dry run shows the price and its source. It doesn't check the 20 % cap.

If the scheduled runs failed because the oracle key was missing, set it again in
the `vns-oracle-prod` GitHub Environment so the next one succeeds without manual
intervention.

