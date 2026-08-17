// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/SignedMessage.sol";

contract SignedMessageTest is Test {
    SignedMessage public sm;
    uint256 signerKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
    address signer;

    function setUp() public {
        sm = new SignedMessage();
        signer = vm.addr(signerKey);
    }

    function _buildMessage() internal view returns (SignedMessage.Message memory) {
        return SignedMessage.Message({
            sender: signer,
            content: "Hello from Arc Testnet!",
            nonce: 0,
            timestamp: block.timestamp
        });
    }

    function _sign(SignedMessage.Message memory message) internal view returns (bytes memory) {
        bytes32 digest = sm.getMessageHash(message);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, digest);
        return abi.encodePacked(r, s, v);
    }

    function testVerifyMessage() public {
        SignedMessage.Message memory message = _buildMessage();
        bytes memory sig = _sign(message);
        bool result = sm.verify(message, sig);
        assertTrue(result);
        assertEq(sm.nonces(signer), 1);
    }

    function testInvalidSignatureReverts() public {
        SignedMessage.Message memory message = _buildMessage();
        bytes memory fakeSig = abi.encodePacked(bytes32(0), bytes32(0), uint8(27));
        vm.expectRevert(SignedMessage.InvalidSignature.selector);
        sm.verify(message, fakeSig);
    }

    function testHashAlreadyUsedReverts() public {
        SignedMessage.Message memory message = _buildMessage();
        bytes memory sig = _sign(message);
        sm.verify(message, sig);
        vm.expectRevert(SignedMessage.InvalidNonce.selector);
        sm.verify(message, sig);
    }

    function testInvalidNonceReverts() public {
        SignedMessage.Message memory message = _buildMessage();
        message.nonce = 99;
        bytes memory sig = _sign(message);
        vm.expectRevert(SignedMessage.InvalidNonce.selector);
        sm.verify(message, sig);
    }

    function testNonceIncrementsAfterVerify() public {
        SignedMessage.Message memory msg1 = _buildMessage();
        bytes memory sig1 = _sign(msg1);
        sm.verify(msg1, sig1);
        assertEq(sm.nonces(signer), 1);

        SignedMessage.Message memory msg2 = SignedMessage.Message({
            sender: signer,
            content: "Second message",
            nonce: 1,
            timestamp: block.timestamp
        });
        bytes memory sig2 = _sign(msg2);
        bool result = sm.verify(msg2, sig2);
        assertTrue(result);
        assertEq(sm.nonces(signer), 2);
    }

    function testDomainSeparatorNotZero() public view {
        assertTrue(sm.DOMAIN_SEPARATOR() != bytes32(0));
    }

    function testChainId() public view {
        assertEq(block.chainid, 31337);
    }
}
