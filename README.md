# Tributary — Recursive Open-Source Dependency-DAG Revenue Waterfalls on Gno.land

<p align="center">
  <img src="logo.png" alt="Tributary Logo" width="128" />
</p>

> **Stop letting downstream dApps pocket 100% of revenue built on open-source packages.**
> Drop a single `ugnot` into any downstream realm and **Tributary** cascades exact integer shares across every upstream package (`App -> AuthLib, SVGKit -> CoreMath`) in one atomic transaction — **DFS cycle-proof, zero-dust conserved, cryptographically lockable, and rendered live as an on-chain SVG waterfall directly inside `gnoweb`.**

---

## Why Tributary Exists (Proof of Contribution, Made Liquid)

Gno.land is the only L1 where smart contracts are transparent Go packages (`p/...`) composed directly by stateful realms (`r/...`). Yet today, when a leaf dApp collects fees in `ugnot`, 100% stays at the tip while the foundational packages it imports earn `0`.

Existing splitters only pay a flat, one-hop recipient list. Real software is a **Directed Acyclic Graph (DAG)** — including diamond dependencies where two midstream libraries (`AVLTree` and `SVGKit`) both depend on the same core library (`CoreMath`).

**Tributary** solves this natively in Gno v1.8.0 with two cleanly separated layers:

1. **Composable Pure-Gno Package (`p/tributary`):** Embed `*tributary.Engine` into any Gno realm in 3 lines of code. Enforces DFS cycle prevention, bounded depth (`<= 8` hops), Kahn topological diamond-DAG settlement, zero-dust integer conservation, cryptographic graph locks, and pure-Gno inline SVG graph rendering via `gno.land/p/nt/svg/v0`.
2. **Live Escrow & Registry Realm (`r/tributary`):** Deployed live on **Gno.land Onyx (`onyx-1`)** with paired Gno v1.8.0 capability-based security (`cur.Previous().IsUserCall()` on `Deposit`, `banker.IsCanonical` on cross-realm `DepositWithBanker`, and strict Checks-Effects-Interactions on `Claim` / `ClaimFor`).

---

## Architecture & Mathematical Guarantees

```text
                ┌─────────────────────────┐
                │   SwapUI (Entry Realm)  │  Deposit: 1,000,000 ugnot
                │   keep 70% | [LOCKED]   │  Retained: 700,000 ugnot
                └───────┬─────────┬───────┘
                   20%  │         │  10%
                        ▼         ▼
             ┌──────────────┐ ┌──────────────┐
             │   AVLTree    │ │    SVGKit    │
             │  keep 75%    │ │  keep 80%    │
             │  -> 150,000  │ │  -> 80,000   │
             └──────┬───────┘ └───────┬──────┘
               25%  │                 │  20%
                    ▼                 ▼
                ┌─────────────────────────┐
                │   CoreMath (Leaf Lib)   │  Convergent Diamond Inflow:
                │   keep 100%             │  50,000 + 20,000 = 70,000 ugnot
                └─────────────────────────┘
      Invariant: 700,000 + 150,000 + 80,000 + 70,000 == 1,000,000 (0 dust lost)
```

### Hard Invariants Enforced On-Chain
- **Zero-Dust Conservation:** Every integer truncation remainder (`amt - sum(edgeShares)`) stays cleanly with the node's own beneficiary. Tested with prime deposits (`999,997 ugnot`) across diamond graphs: `sum(credited) == deposit` down to the last `1 ugnot`.
- **Cycle-Proof DFS Guard (`SetSplits`):** Runs iterative DFS (`canReach`) before mutating state — self-loops (`A -> A`) and multi-hop indirect cycles (`A -> B -> C -> A`) abort atomically with `ErrCycleDetected`.
- **Diamond-DAG Exact Convergence (Kahn Topological Order):** Computes deterministic topological order over the reachable subgraph so convergent upstream leaves (`CoreMath`) accumulate inflows from every incoming path in a single pass with bounded gas (`MaxDepth = 8`, `MaxEdgesPerNode = 12`).
- **Cryptographic Anti-Rug Lock (`Lock`):** Once a maintainer calls `Lock(id)`, splits and beneficiary are permanently frozen on-chain (`[LOCK]` badge in SVG + `gnoweb`), giving downstream funders verifiable assurance that upstream royalties can never be stripped.
- **Gno v1.8.0 Capability Security:**
  - `Deposit`: Paired `cur.Previous().IsUserCall()` + `unsafe.OriginSend().AmountOf("ugnot")` guard (identical to `r/sys/namereg/v0`) prevents phantom-send TOCTOU from intermediate/ephemeral realms.
  - `DepositWithBanker`: Validates `banker.IsCanonical(senderBanker)` so composable realms can stream revenue safely without spoofed bankers.
  - `Claim` / `ClaimFor`: Zeroes pending ledger balance BEFORE invoking `banker.NewBanker(banker.BankerTypeRealmSend, cur).SendCoins(...)` (strict Checks-Effects-Interactions).

---

## Live Deployment & Links (`onyx-1`)

- **Testnet Network:** Gno.land Onyx (`onyx-1`, `https://rpc.onyx.testnets.gno.land:443`)
- **Live Package (`p/tributary`):** `https://onyx.testnets.gno.land/p/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary`
- **Live Core Realm (`r/tributary`):** `https://onyx.testnets.gno.land/r/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary`
- **Live Composable Consumer Realm (`r/tributary_demo`):** `https://onyx.testnets.gno.land/r/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary_demo` (proves 5-line cross-realm fee streaming via `DepositWithBanker`)
- **Interactive Simulator & Live RPC Explorer:** `https://oktayudha05.github.io/tributary/`
- **Deployer Address:** `g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63`

---

## Quick Start (Test Locally & Interact on Onyx-1)

### 1. Run Full Gno v1.8.0 Test Suite (`p/tributary` + `r/tributary`)

```bash
gno test -v ./p/tributary ./r/tributary
```

### 2. Import `p/tributary` in Any Gno Realm (3 Lines)

```go
import ptrib "gno.land/p/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary"

var waterfall = ptrib.NewEngine()
// Register nodes, SetSplits, Lock, Route deposits, and pair DeductClaim with chain/banker!
```

### 3. Interact Directly on Onyx-1 via `gnokey`

```bash
# Register a node
gnokey maketx call \
  -pkgpath gno.land/r/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary \
  -func Register -args my-app -args "MyApp" -args "gno.land/r/demo/myapp" -args "" \
  -gas-fee 100000ugnot -gas-wanted 5000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 -broadcast <key>

# Wire upstream dependencies (20% to avl-tree, 10% to svg-kit)
gnokey maketx call \
  -pkgpath gno.land/r/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary \
  -func SetSplits -args my-app -args "avl-tree:2000:storage,svg-kit:1000:charts" \
  -gas-fee 100000ugnot -gas-wanted 5000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 -broadcast <key>

# Deposit 1 GNOT — cascades automatically across the entire DAG!
gnokey maketx call \
  -pkgpath gno.land/r/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary \
  -func Deposit -args swap-ui -args "protocol fees" \
  -send 1000000ugnot -gas-fee 100000ugnot -gas-wanted 5000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 -broadcast <key>

# Claim accrued ugnot
gnokey maketx call \
  -pkgpath gno.land/r/g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63/tributary \
  -func Claim \
  -gas-fee 100000ugnot -gas-wanted 3000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 -broadcast <key>
```

---

## License

MIT
