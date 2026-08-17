import os
import time
from web3 import Web3
from eth_account import Account
from eth_account.messages import encode_typed_data
from dotenv import load_dotenv

load_dotenv(os.path.expanduser("~/.env_arc"))

RPC = "https://arc-testnet.drpc.org"
w3 = Web3(Web3.HTTPProvider(RPC))
PRIVATE_KEY = os.getenv("PRIVATE_KEY")
account = Account.from_key(PRIVATE_KEY)

CONTRACT = "0xd32606Ed5f551AdA249182537b350Caf1e8d24c4"
CHAIN_ID = 5042002

ABI = [
    {"name": "verify", "type": "function", "stateMutability": "nonpayable",
     "inputs": [{"components": [{"name": "sender","type": "address"},{"name": "content","type": "string"},{"name": "nonce","type": "uint256"},{"name": "timestamp","type": "uint256"}],"name": "message","type": "tuple"},{"name": "signature","type": "bytes"}],
     "outputs": [{"type": "bool"}]},
    {"name": "nonces", "type": "function", "stateMutability": "view",
     "inputs": [{"name": "", "type": "address"}], "outputs": [{"type": "uint256"}]},
    {"name": "DOMAIN_SEPARATOR", "type": "function", "stateMutability": "view",
     "inputs": [], "outputs": [{"type": "bytes32"}]},
]

contract = w3.eth.contract(address=CONTRACT, abi=ABI)
nonce = contract.functions.nonces(account.address).call()
timestamp = int(time.time())
content = "Hello from Arc Testnet! EIP-712 signed message — consumeobeydie"

domain = {
    "name": "SignedMessage",
    "version": "1",
    "chainId": CHAIN_ID,
    "verifyingContract": CONTRACT,
}

types = {
    "Message": [
        {"name": "sender", "type": "address"},
        {"name": "content", "type": "string"},
        {"name": "nonce", "type": "uint256"},
        {"name": "timestamp", "type": "uint256"},
    ]
}

message_data = {
    "sender": account.address,
    "content": content,
    "nonce": nonce,
    "timestamp": timestamp,
}

structured = encode_typed_data(domain_data=domain, message_types=types, message_data=message_data)
signed = account.sign_message(structured)
print(f"Signer: {account.address}")
print(f"Content: {content}")
print(f"Nonce: {nonce}")
print(f"Signature: {signed.signature.hex()}")

tx = contract.functions.verify(
    (account.address, content, nonce, timestamp),
    signed.signature
).build_transaction({
    "from": account.address,
    "nonce": w3.eth.get_transaction_count(account.address),
    "gas": 200000,
    "gasPrice": w3.eth.gas_price,
    "chainId": CHAIN_ID,
})

signed_tx = w3.eth.account.sign_transaction(tx, PRIVATE_KEY)
tx_hash = w3.eth.send_raw_transaction(signed_tx.raw_transaction)
receipt = w3.eth.wait_for_transaction_receipt(tx_hash)
print(f"\n✅ TX Hash: {tx_hash.hex()}")
print(f"✅ Status: {'Success' if receipt.status == 1 else 'Failed'}")
print(f"✅ ArcScan: https://testnet.arcscan.app/tx/{tx_hash.hex()}")
