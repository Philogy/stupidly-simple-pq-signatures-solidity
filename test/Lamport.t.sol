// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Lamport} from "../src/Lamport.sol";
import {LamportKeys} from "../script/LamportKeys.sol";

contract LamportTest is Test {
    function testFuzz_optimizedMatchesReference(bytes32 digest, bytes32[9][32] calldata sig) public pure {
        assertEq(Lamport.lamport8BitRecoverOptimized(digest, sig), Lamport.lamport8BitRecover(digest, sig));
    }

    function testFuzz_optimizedRecoversRealKey(bytes32 seed, uint64 k, bytes32 digest) public view {
        bytes32[9][32] memory sig = LamportKeys.sign(seed, k, digest);
        assertEq(this.recoverOptimized(digest, sig), LamportKeys.pkHash(seed, k));
    }

    function recoverOptimized(bytes32 digest, bytes32[9][32] calldata sig) external pure returns (bytes32) {
        return Lamport.lamport8BitRecoverOptimized(digest, sig);
    }
}
