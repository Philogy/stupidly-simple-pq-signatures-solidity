// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Script} from "forge-std/Script.sol";
import {SafeLamportSigner} from "../src/SafeLamportSigner.sol";
import {LamportKeys} from "./LamportKeys.sol";

contract SafeLamportSignerScript is Script {
    function pkHash(uint256 chainId, address safe) external view returns (bytes32) {
        return LamportKeys.pkHash(LamportKeys.domainSeed(vm.envBytes32("PQ_SEED"), chainId, safe), 0);
    }

    function sign(SafeLamportSigner signer, bytes32 safeTxHash, uint256 k)
        external
        view
        returns (bytes32 next, bytes32[9][32] memory sig)
    {
        bytes32 seed = LamportKeys.domainSeed(vm.envBytes32("PQ_SEED"), block.chainid, address(signer.safe()));
        require(signer.nonce() == k, "signer nonce moved");
        require(signer.pkHash() == LamportKeys.pkHash(seed, k), "seed does not match signer");

        next = LamportKeys.pkHash(seed, k + 1);
        sig = LamportKeys.sign(seed, k, signer.digest(safeTxHash, next));
    }

    function submit(SafeLamportSigner signer, bytes32 safeTxHash, bytes32 next, bytes32[9][32] calldata sig) external {
        vm.broadcast();
        signer.approve(safeTxHash, next, sig);
    }
}
