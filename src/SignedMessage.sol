// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/// @title SignedMessage
/// @notice EIP-712 typed data signature verification on Arc Testnet
contract SignedMessage {

    string public constant NAME = "SignedMessage";
    string public constant VERSION = "1";

    bytes32 public immutable DOMAIN_SEPARATOR;
    bytes32 public constant MESSAGE_TYPEHASH = keccak256(
        "Message(address sender,string content,uint256 nonce,uint256 timestamp)"
    );

    struct Message {
        address sender;
        string  content;
        uint256 nonce;
        uint256 timestamp;
    }

    mapping(address => uint256) public nonces;
    mapping(bytes32 => bool)    public usedHashes;

    event MessageVerified(
        address indexed signer,
        string  content,
        uint256 nonce,
        uint256 timestamp,
        bytes32 messageHash
    );

    error InvalidSignature();
    error HashAlreadyUsed();
    error InvalidNonce();

    constructor() {
        DOMAIN_SEPARATOR = keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(NAME)),
            keccak256(bytes(VERSION)),
            block.chainid,
            address(this)
        ));
    }

    function verify(Message calldata message, bytes calldata signature)
        external returns (bool)
    {
        if (message.nonce != nonces[message.sender]) revert InvalidNonce();

        bytes32 structHash = keccak256(abi.encode(
            MESSAGE_TYPEHASH,
            message.sender,
            keccak256(bytes(message.content)),
            message.nonce,
            message.timestamp
        ));

        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash));

        if (usedHashes[digest]) revert HashAlreadyUsed();

        address recovered = _recover(digest, signature);
        if (recovered != message.sender) revert InvalidSignature();

        usedHashes[digest] = true;
        nonces[message.sender]++;

        emit MessageVerified(message.sender, message.content, message.nonce, message.timestamp, digest);
        return true;
    }

    function getMessageHash(Message calldata message) external view returns (bytes32) {
        bytes32 structHash = keccak256(abi.encode(
            MESSAGE_TYPEHASH,
            message.sender,
            keccak256(bytes(message.content)),
            message.nonce,
            message.timestamp
        ));
        return keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash));
    }

    function _recover(bytes32 digest, bytes calldata sig) internal pure returns (address) {
        require(sig.length == 65, "Invalid signature length");
        bytes32 r; bytes32 s; uint8 v;
        assembly {
            r := calldataload(sig.offset)
            s := calldataload(add(sig.offset, 32))
            v := byte(0, calldataload(add(sig.offset, 64)))
        }
        if (v < 27) v += 27;
        return ecrecover(digest, v, r, s);
    }
}
