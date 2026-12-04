// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

library Lamport {
    uint256 internal constant DEPTH = 8;
    uint256 internal constant CHUNKS = 32;

    function lamport8BitRecover(bytes32 digest, bytes32[DEPTH + 1][CHUNKS] calldata sig)
        internal
        pure
        returns (bytes32)
    {
        bytes32[CHUNKS] memory roots;
        for (uint256 i = 0; i < CHUNKS; ++i) {
            uint256 value = uint8(digest[i]);
            bytes32 node = keccak256(abi.encode(sig[i][0]));
            for (uint256 j = 0; j < DEPTH; ++j) {
                bytes32 sibling = sig[i][j + 1];
                node =
                    (value >> j) & 1 == 0 ? keccak256(abi.encode(node, sibling)) : keccak256(abi.encode(sibling, node));
            }
            roots[i] = node;
        }
        return keccak256(abi.encode(roots));
    }

    /// @dev DO NOT USE: Pectra's EIP-7623 calldata floor cost makes the ~70k
    /// saved on verification gas not influence the final cost of the
    /// transaction anyway.
    function lamport8BitRecoverOptimized(bytes32 digest, bytes32[DEPTH + 1][CHUNKS] calldata sig)
        internal
        pure
        returns (bytes32 recoveredPubKey)
    {
        bytes32[CHUNKS] memory roots;
        for (uint256 i = 0; i < CHUNKS; ++i) {
            assembly ("memory-safe") {
                let value := byte(i, digest)

                mstore(0x00, calldataload(add(sig, shl(5, mul(i, add(DEPTH, 1))))))
                let node := keccak256(0x00, 0x20)

                let j := 0

                for {} 1 {} {
                    let nodePtr := shl(5, and(1, shr(j, value)))

                    mstore(nodePtr, node)
                    j := add(j, 1)
                    mstore(xor(0x20, nodePtr), calldataload(add(sig, shl(5, add(j, mul(i, add(DEPTH, 1)))))))
                    node := keccak256(0x00, 0x40)

                    if iszero(lt(j, DEPTH)) {
                        break
                    }
                }

                mstore(add(roots, shl(5, i)), node)
            }
        }

        assembly ("memory-safe") {
            recoveredPubKey := keccak256(roots, mul(CHUNKS, 32))
        }
    }
}

