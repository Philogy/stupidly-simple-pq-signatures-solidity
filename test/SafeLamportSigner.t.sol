// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {SafeLamportSigner, ISafe} from "../src/SafeLamportSigner.sol";
import {LamportKeys} from "../script/LamportKeys.sol";

contract MockSafe is ISafe {
    mapping(address => mapping(bytes32 => bool)) public approved;

    function approveHash(bytes32 hashToApprove) external {
        approved[msg.sender][hashToApprove] = true;
    }
}

contract SafeLamportSignerTest is Test {
    bytes32 constant SEED = keccak256("seed");
    bytes32 constant SAFE_TX_HASH = keccak256("safe tx");

    MockSafe safe = new MockSafe();
    SafeLamportSigner signer = new SafeLamportSigner(ISafe(address(safe)), LamportKeys.pkHash(SEED, 0));
    bytes32 next = LamportKeys.pkHash(SEED, 1);

    function test_approveApprovesAndRotates() public {
        signer.approve(SAFE_TX_HASH, next, _sign(signer, 0, SAFE_TX_HASH, next));

        assertTrue(safe.approved(address(signer), SAFE_TX_HASH));
        assertEq(signer.pkHash(), next);
        assertEq(signer.nonce(), 1);
    }

    function test_revertsOnInvalidSignature() public {
        bytes32[9][32] memory sig = _sign(signer, 0, SAFE_TX_HASH, next);
        sig[7][3] ^= bytes32(uint256(1));

        vm.expectRevert(SafeLamportSigner.InvalidSignature.selector);
        signer.approve(SAFE_TX_HASH, next, sig);
    }

    function test_revertsOnReplayAfterRotation() public {
        bytes32[9][32] memory sig = _sign(signer, 0, SAFE_TX_HASH, next);
        signer.approve(SAFE_TX_HASH, next, sig);

        vm.expectRevert(SafeLamportSigner.InvalidSignature.selector);
        signer.approve(SAFE_TX_HASH, next, sig);
    }

    function test_revertsOnOtherSafeTxHash() public {
        bytes32[9][32] memory sig = _sign(signer, 0, SAFE_TX_HASH, next);

        vm.expectRevert(SafeLamportSigner.InvalidSignature.selector);
        signer.approve(keccak256("other safe tx"), next, sig);
    }

    function test_revertsOnOtherNextPkHash() public {
        bytes32[9][32] memory sig = _sign(signer, 0, SAFE_TX_HASH, next);

        vm.expectRevert(SafeLamportSigner.InvalidSignature.selector);
        signer.approve(SAFE_TX_HASH, LamportKeys.pkHash(SEED, 2), sig);
    }

    function test_revertsOnOtherChain() public {
        bytes32[9][32] memory sig = _sign(signer, 0, SAFE_TX_HASH, next);
        vm.chainId(block.chainid + 1);

        vm.expectRevert(SafeLamportSigner.InvalidSignature.selector);
        signer.approve(SAFE_TX_HASH, next, sig);
    }

    function test_revertsOnOtherSigner() public {
        SafeLamportSigner other = new SafeLamportSigner(ISafe(address(safe)), LamportKeys.pkHash(SEED, 0));
        bytes32[9][32] memory sig = _sign(signer, 0, SAFE_TX_HASH, next);

        vm.expectRevert(SafeLamportSigner.InvalidSignature.selector);
        other.approve(SAFE_TX_HASH, next, sig);
    }

    function _sign(SafeLamportSigner s, uint256 k, bytes32 safeTxHash, bytes32 nextPkHash)
        internal
        view
        returns (bytes32[9][32] memory)
    {
        return LamportKeys.sign(SEED, k, s.digest(safeTxHash, nextPkHash));
    }
}
