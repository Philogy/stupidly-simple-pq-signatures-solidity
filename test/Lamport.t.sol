// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Lamport} from "../src/Lamport.sol";
import {LamportKeys} from "../script/LamportKeys.sol";

contract LamportTest is Test {
    function recover(bytes32 digest, bytes32[9][32] calldata sig) external pure returns (bytes32) {
        return Lamport.lamport8BitRecover(digest, sig);
    }

    function testFuzz_recoversSignerKey(bytes32 seed, uint256 k, bytes32 digest) public view {
        assertEq(this.recover(digest, LamportKeys.sign(seed, k, digest)), LamportKeys.pkHash(seed, k));
    }

    function testFuzz_rejectsTamperedWord(
        bytes32 seed,
        uint256 nonce,
        bytes32 digest,
        uint256 i,
        uint256 j,
        bytes32 mask
    ) public view {
        i = bound(i, 0, 31);
        j = bound(j, 0, 8);
        vm.assume(mask != 0);

        bytes32[9][32] memory sig = LamportKeys.sign(seed, nonce, digest);
        sig[i][j] ^= mask;
        assertNotEq(this.recover(digest, sig), LamportKeys.pkHash(seed, nonce));
    }

    function testFuzz_rejectsOtherDigest(bytes32 seed, uint256 nonce, bytes32 digest, uint256 mask) public view {
        vm.assume(mask != 0);
        bytes32[9][32] memory sig = LamportKeys.sign(seed, nonce, digest);
        bytes32 other = digest ^ bytes32(mask);
        assertNotEq(this.recover(other, sig), LamportKeys.pkHash(seed, nonce));
    }
}
