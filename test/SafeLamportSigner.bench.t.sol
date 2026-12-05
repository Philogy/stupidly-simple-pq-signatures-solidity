// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Safe} from "safe-smart-account/contracts/Safe.sol";
import {SafeProxyFactory} from "safe-smart-account/contracts/proxies/SafeProxyFactory.sol";
import {Enum} from "safe-smart-account/contracts/common/Enum.sol";
import {SafeLamportSigner, ISafe} from "../src/SafeLamportSigner.sol";
import {LamportKeys} from "../script/LamportKeys.sol";

contract SafeLamportSignerBench is Test {
    bytes32 SEED;

    uint256 ownerKey = 0xA11CE;
    address owner = vm.addr(ownerKey);
    address recipient = makeAddr("recipient");
    Safe safe;
    SafeLamportSigner signer;

    function setUp() public {
        address[] memory owners = new address[](1);
        owners[0] = owner;
        bytes memory init =
            abi.encodeCall(Safe.setup, (owners, 1, address(0), "", address(0), address(0), 0, payable(address(0))));
        safe = Safe(payable(address(new SafeProxyFactory().createProxyWithNonce(address(new Safe()), init, 0))));
        vm.deal(address(safe), 10 ether);

        SEED = LamportKeys.domainSeed(keccak256("seed"), block.chainid, address(safe));
        signer = new SafeLamportSigner(ISafe(address(safe)), LamportKeys.pkHash(SEED, 0));

        bytes memory addOwner = abi.encodeCall(safe.addOwnerWithThreshold, (address(signer), 2));
        bytes32 h = _safeTxHash(address(safe), 0, addOwner);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerKey, h);
        _exec(address(safe), 0, addOwner, abi.encodePacked(r, s, v));
    }

    function test_approveAndExecute() public {
        _approveAndExecute(0, "approve (first)", "execTransaction (first)");
        _approveAndExecute(1, "approve", "execTransaction");
    }

    function _approveAndExecute(uint256 k, string memory approveName, string memory execName) internal {
        bytes32 h = _safeTxHash(recipient, 1 ether, "");
        bytes32 next = LamportKeys.pkHash(SEED, k + 1);
        bytes32[9][32] memory sig = LamportKeys.sign(SEED, k, signer.digest(h, next));

        signer.approve(h, next, sig);
        vm.snapshotGasLastFrame(approveName);

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerKey, h);
        bytes memory ownerSig = abi.encodePacked(r, s, v);
        bytes memory signerSig = abi.encodePacked(uint256(uint160(address(signer))), uint256(0), uint8(1));
        _exec(
            recipient,
            1 ether,
            "",
            owner < address(signer) ? bytes.concat(ownerSig, signerSig) : bytes.concat(signerSig, ownerSig)
        );
        vm.snapshotGasLastFrame(execName);

        assertEq(signer.nonce(), k + 1);
    }

    function _safeTxHash(address to, uint256 value, bytes memory data) internal view returns (bytes32) {
        return
            safe.getTransactionHash(to, value, data, Enum.Operation.Call, 0, 0, 0, address(0), address(0), safe.nonce());
    }

    function _exec(address to, uint256 value, bytes memory data, bytes memory signatures) internal {
        safe.execTransaction(to, value, data, Enum.Operation.Call, 0, 0, 0, address(0), payable(address(0)), signatures);
    }
}
