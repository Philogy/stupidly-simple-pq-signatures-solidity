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
    error InvalidPubKey();

    constructor(ISafe safe_, bytes32 pkHash_) {
        require(pkHash_ != 0, InvalidPubKey());
        safe = safe_;
        pkHash = pkHash_;
    }

    function digest(bytes32 safeTxHash, bytes32 nextPkHash) public view returns (bytes32) {
        return keccak256(abi.encode(block.chainid, address(this), nonce, safeTxHash, nextPkHash));
    }

    function approve(bytes32 safeTxHash, bytes32 nextPkHash, bytes32[9][32] calldata sig) external {
        require(Lamport.lamport8BitRecover(digest(safeTxHash, nextPkHash), sig) == pkHash, InvalidSignature());
        require(nextPkHash != 0, InvalidPubKey());
        pkHash = nextPkHash;
        ++nonce;
        safe.approveHash(safeTxHash);
    }
}
