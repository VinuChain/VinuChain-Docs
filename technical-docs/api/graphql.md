---
description: VinuExplorer GraphQL
---

# GraphQL

## **Access GraphQL API**

Open [GraphiQL](https://vinuexplorer.org/graphiql) to explore VinuExplorer’s GraphQL API in your browser. The screenshot shows where to find **GraphQL** in the **API** menu.

<figure><img src="../../.gitbook/assets/image (3).png" alt="GraphQL highlighted in the explorer’s dropdown menu."><figcaption></figcaption></figure>

You can also send a query with an HTTP client.

```
curl 'https://mainnet.vinuexplorer.org/api/v1/graphql' \
  -H 'Content-Type: application/json' \
  -d '{"query":"{transaction(hash:\"0x20f4e2074d120a5db1fc96a371a2eb4581ea71bc99e076376b8cc923abb71b3f\"){blockNumber toAddressHash fromAddressHash createdContractAddressHash value status nonce hash error gas gasPrice gasUsed cumulativeGasUsed id index input r s v}}"}'
```

## **Queries**

VinuExplorer's GraphQL API provides queries and a subscription. You can view them in the GraphQL interface in the `Docs` menu.

Example Queries:

| Query                                           | Description                 | Example                                                                                                                                  |
| ----------------------------------------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| address(hash: AddressHash!): Address            | Gets an address by hash     | {address(hash: "0xFC00FACE00000000000000000000000000000000") {hash, contractCode} }                                                      |
| addresses (hashes: \[AddressHash!]): \[Address] | Gets addresses by hashes    | {addresses(hashes: \["0xFC00FACE00000000000000000000000000000000", "0xb2fbf7291b0500896ed7557a0c6bef74c514fa15"]) {hash, contractCode} } |
| block(number: Int!): Block                      | Gets a block by number      | {block(number: 1) {parentHash, size, nonce\}}                                                                                            |
| transaction (hash: FullHash!): Transaction      | Gets a transaction by hash. | {transaction(hash: "0x20f4e2074d120a5db1fc96a371a2eb4581ea71bc99e076376b8cc923abb71b3f") {input, gasUsed\}}                              |

```
{
  address(hash: "0x...") {
    transactions(first:5) {
      edges {
        node {
          blockNumber
          createdContractAddressHash
          fromAddressHash
          gas
          hash
        }
      }
    }
  }
}
```

Note that transactions can accept the following arguments:

* first
* after
* before

[_VinuExplorer_](https://vinuexplorer.org) _is a port of_ [_Blockscout_](https://docs.blockscout.com/)_._
