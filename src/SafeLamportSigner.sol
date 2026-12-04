// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Lamport} from "./Lamport.sol";

interface ISafe {
    function approveHash(bytes32 hashToApprove) external;
}

contract SafeLamportSigner {
    ISafe public immutable safe;
    bytes32 public pkHash;
    uint256 public nonce;

    error InvalidSignature();

    constructor(ISafe safe_, bytes32 pkHash_) {
        safe = safe_;
        pkHash = pkHash_;
    }

    function digest(bytes32 safeTxHash, bytes32 nextPkHash) public view returns (bytes32) {
        return keccak256(abi.encode(block.chainid, address(this), nonce, safeTxHash, nextPkHash));
    }

    function approve(bytes32 safeTxHash, bytes32 nextPkHash, bytes32[9][32] calldata sig) external {
        require(Lamport.lamport8BitRecover(digest(safeTxHash, nextPkHash), sig) == pkHash, InvalidSignature());
        pkHash = nextPkHash;
        ++nonce;
        safe.approveHash(safeTxHash);
    }
}
