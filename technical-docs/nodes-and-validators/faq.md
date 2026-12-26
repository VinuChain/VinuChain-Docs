# FAQ

## Node requirements

See [Node Specifications](read-only-node.md#node-specifications). An API node in archive mode needs more storage.

## Types of Opera nodes

* **Read node:** A read node can sync the latest events from the network. Users can submit their transactions into a read node. Transactions will be propagated to the other nodes of the network. A read node is usually run locally, unless you expose it to the outside (with --http, or --ws flag).
* **Validator node:** A validator node can emit new events and they confirm events together with the other validators. Events are propagated to other peer nodes in the network. Users can submit transactions into their own validators, or they can submit transactions to a read node or API node, and then transactions will be propagated across the network.
* **API node:** An API node is functionally similar to a read node. Unlike a read node, an API node keeps all the history of the blocks it processes (transactions, balances, smart contract interactions), which needs `--gcmode archive`. An API node is often exposed to the public via --http or --ws flag.
* **Tracing node:** A tracing node is an API node, which has a full history plus additional information for tracing (`--tracenode`). Users can perform tracing queries on a tracing node.

## Sync modes

* Full syncmode: This allows a node to sync every new blocks from the network. The flag is `--syncmode full`. The sync mode is full by default,  if `--syncmode` is not specified.
* Snap syncmode: This mode is enabled with a `--syncmode snap`. It will sync in snap sync mode, and so it will not download and store every event like in the full syncmode. Thus, it's not suitable for API or tracing node, which requires to store all the historical data.

## Data pruning

See [Pruning node state](troubleshooting.md#id-2.-pruning-node-state). Archive mode (`--gcmode archive`) turns pruning off and keeps the state of every block. Use it for API and tracing nodes.

## Cache size

One can specify the cache size by --cache \<size in MB>.

The default value of cache size is 3600 MB.

Nodes tend to sync faster with a larger cache size.

## Transaction ordering

Transactions in blocks aren't necessarily sorted by gas price. Even though transactions in each event and in the txpool are sorted by gas price, events are sorted by their topological ordering in the DAG.

A new block includes transactions from multiple confirmed events in that topological order, which is used by Lachesis - a DAG aBFT consensus algorithm.

## Penalty for unspent gas

It is recommended that you make sure to submit transactions with a reasonable gas limit amount.

This is because transactions with excessive gas limits will have less chance to be included, due to a gas limit for each block, and the originating power of validators.\
\
There is a penalty of 10% for unspent gas. This penalty is a disincentive against excessive transaction gas limits.

The disincentive is necessary because VinuChain (Lachesis DAG-BFT) is leaderless — blocks are not known in advance to a validator (unlike an Ethereum miner) until blocks are created from confirmed events. There is no single proposer who can originate transactions for a whole block, so validators do not know the used gas in advance.
