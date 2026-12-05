// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

library LamportKeys {
    function domainSeed(bytes32 seed, uint256 chainId, address safe) internal pure returns (bytes32) {
        return keccak256(abi.encode(seed, chainId, safe));
    }

    function secret(bytes32 seed, uint256 k, uint256 i, uint256 value) internal pure returns (bytes32) {
        return keccak256(abi.encode(seed, k, i, value));
    }

    function pkHash(bytes32 seed, uint256 k) internal pure returns (bytes32) {
        bytes32[32] memory roots;
        for (uint256 i = 0; i < 32; ++i) {
            (roots[i],) = tree(seed, k, i, 0);
        }
        return keccak256(abi.encode(roots));
    }

    function sign(bytes32 seed, uint256 k, bytes32 digest) internal pure returns (bytes32[9][32] memory sig) {
        for (uint256 i = 0; i < 32; ++i) {
            uint256 value = uint8(digest[i]);
            sig[i][0] = secret(seed, k, i, value);
            (, bytes32[8] memory path) = tree(seed, k, i, value);
            for (uint256 j = 0; j < 8; ++j) {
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
        for (uint256 v = 0; v < 256; ++v) {
            layer[v] = keccak256(abi.encode(secret(seed, k, i, v)));
        }
        uint256 index = value;
        uint256 width = 128;
        for (uint256 j = 0; j < 8; ++j) {
            path[j] = layer[index ^ 1];
            uint256 li = 0;
            for (uint256 n = 0; n < width; ++n) {
                layer[n] = keccak256(abi.encode(layer[li++], layer[li++]));
            }
            width = width / 2;
            index = index / 2;
        }
        root = layer[0];
    }
}
