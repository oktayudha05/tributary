#!/usr/bin/env bash
set -euo pipefail

KEY="${1:-kestrel_dev}"
CHAIN_ID="onyx-1"
REMOTE="https://rpc.onyx.testnets.gno.land:443"
ADDR="g196fz02krdlf6fc7a7p2w8e4rkywepwn5c9nh63"
PKG_PATH="gno.land/p/${ADDR}/tributary"
REALM_PATH="gno.land/r/${ADDR}/tributary"
GNOKEY="${GNOKEY:-$HOME/.local/bin/gnokey}"

echo "==> 1. Deploying pure package ${PKG_PATH}"
printf "\n" | "$GNOKEY" maketx addpkg \
  -pkgpath "$PKG_PATH" \
  -pkgdir ./p/tributary \
  -gas-fee 1000000ugnot \
  -gas-wanted 55000000 \
  -max-deposit 20000000ugnot \
  -chainid "$CHAIN_ID" \
  -remote "$REMOTE" \
  -broadcast \
  -insecure-password-stdin \
  "$KEY"

echo "==> 2. Deploying stateful realm ${REALM_PATH}"
printf "\n" | "$GNOKEY" maketx addpkg \
  -pkgpath "$REALM_PATH" \
  -pkgdir ./r/tributary \
  -gas-fee 1000000ugnot \
  -gas-wanted 55000000 \
  -max-deposit 20000000ugnot \
  -chainid "$CHAIN_ID" \
  -remote "$REMOTE" \
  -broadcast \
  -insecure-password-stdin \
  "$KEY"

call_tx() {
  printf "\n" | "$GNOKEY" maketx call \
    -pkgpath "$REALM_PATH" \
    "$@" \
    -gas-fee 300000ugnot \
    -gas-wanted 15000000 \
    -chainid "$CHAIN_ID" \
    -remote "$REMOTE" \
    -broadcast \
    -insecure-password-stdin \
    "$KEY"
}

echo "==> 3. Seeding live 4-node Diamond Dependency DAG on Onyx-1"
call_tx -func Register -args core-math -args "CoreMath" -args "gno.land/p/nt/ufmt/v0" -args "$ADDR"
call_tx -func Register -args avl-tree  -args "AVLTree"  -args "gno.land/p/nt/avl/v0"  -args "$ADDR"
call_tx -func Register -args svg-kit   -args "SVGKit"   -args "gno.land/p/nt/svg/v0"  -args "$ADDR"
call_tx -func Register -args swap-ui   -args "SwapUI"   -args "$REALM_PATH"           -args "$ADDR"

echo "==> 4. Wiring Diamond Dependency Splits (SwapUI -> AVLTree & SVGKit -> CoreMath)"
call_tx -func SetSplits -args avl-tree -args "core-math:2500:primitives"
call_tx -func SetSplits -args svg-kit  -args "core-math:2000:geometry"
call_tx -func SetSplits -args swap-ui  -args "avl-tree:2000:storage,svg-kit:1000:charts"

echo "==> 5. Cryptographically Locking SwapUI & CoreMath"
call_tx -func Lock -args swap-ui
call_tx -func Lock -args core-math

echo "==> 6. Routing Prime Deposit (999,997 ugnot) Through Live Waterfall"
call_tx -func Deposit -args swap-ui -args "Genesis diamond waterfall (0 dust proof)" -send 999997ugnot

echo "==> 7. Executing Real On-Chain Claim()"
call_tx -func Claim

DEMO_PATH="gno.land/r/${ADDR}/tributary_demo"
echo "==> 8. Deploying Composable Consumer Realm ${DEMO_PATH}"
printf "\n" | "$GNOKEY" maketx addpkg \
  -pkgpath "$DEMO_PATH" \
  -pkgdir ./r/tributary_demo \
  -gas-fee 1000000ugnot \
  -gas-wanted 55000000 \
  -max-deposit 20000000ugnot \
  -chainid "$CHAIN_ID" \
  -remote "$REMOTE" \
  -broadcast \
  -insecure-password-stdin \
  "$KEY"

echo "==> 9. Executing Cross-Realm Composable SwapDemo (10% auto-streamed via DepositWithBanker)"
printf "\n" | "$GNOKEY" maketx call \
  -pkgpath "$DEMO_PATH" \
  -func SwapDemo -args "cross-realm waterfall proof" \
  -send 500000ugnot \
  -gas-fee 300000ugnot \
  -gas-wanted 15000000 \
  -chainid "$CHAIN_ID" \
  -remote "$REMOTE" \
  -broadcast \
  -insecure-password-stdin \
  "$KEY"

echo "==> DONE! Live at https://onyx.testnets.gno.land/r/${ADDR}/tributary and https://onyx.testnets.gno.land/r/${ADDR}/tributary_demo"
