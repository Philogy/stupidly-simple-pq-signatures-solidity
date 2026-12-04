// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

library LamportKeys {
    function secret(bytes32 seed, uint256 k, uint256 i, uint256 value) internal pure returns (bytes32) {
        return keccak256(abi.encode(seed, k, i, value));
    }

    function pkHash(bytes32 seed, uint256 k) internal pure returns (bytes32) {
        bytes32[32] memory roots;
        for (uint256 i; i < 32; ++i) {
            (roots[i],) = tree(seed, k, i, 0);
        }
        return keccak256(abi.encode(roots));
    }

    function sign(bytes32 seed, uint256 k, bytes32 digest) internal pure returns (bytes32[9][32] memory sig) {
        for (uint256 i; i < 32; ++i) {
            uint256 value = uint8(digest[i]);
            sig[i][0] = secret(seed, k, i, value);
            (, bytes32[8] memory path) = tree(seed, k, i, value);
            for (uint256 j; j < 8; ++j) {
                sig[i][j + 1] = path[j];
            }
        }
    }

    function tree(bytes32 seed, uint256 k, uint256 i, uint256 value)
        internal
        pure
        returns (bytes32 root, bytes32[8] memory path)
    {
        bytes32[256] memory layer;
        for (uint256 v; v < 256; ++v) {
            layer[v] = keccak256(abi.encode(secret(seed, k, i, v)));
        }
        uint256 index = value;
        for (uint256 j; j < 8; ++j) {
            path[j] = layer[index ^ 1];
            for (uint256 n; n < 256 >> (j + 1); ++n) {
                layer[n] = keccak256(abi.encode(layer[2 * n], layer[2 * n + 1]));
            }
            index >>= 1;
        }
        root = layer[0];
    }
}
